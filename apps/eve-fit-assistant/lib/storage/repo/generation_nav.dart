import "package:efa_error/efa_error.dart";
import "package:efa_proto/generation_resources.pb.dart";
import "package:efa_proto/resource_index.pb.dart";
import "package:efa_proto/server_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/storage/repo/models/channel_registry.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:eve_fit_assistant/storage/repo/resource_policy.dart";
import "package:eve_fit_assistant/storage/repo/resource_resolution.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fpdart/fpdart.dart";
import "package:protobuf/protobuf.dart" show InvalidProtocolBufferException;

class GenerationNavError implements Exception {
  const GenerationNavError({
    required this.error,
    required this.retryable,
    this.requiresAppUpdate = false,
    this.cancelled = false,
  });

  factory GenerationNavError.fromCatalog(CatalogError failure) => GenerationNavError(
    error: failure.error,
    retryable: failure.retryable,
    cancelled: failure.cancelled,
  );

  final ErrorInfo error;
  final bool retryable;
  final bool requiresAppUpdate;
  final bool cancelled;
}

class ChannelOverview {
  const ChannelOverview({required this.channels, required this.defaultChannel});

  final IMap<String, ChannelEntry> channels;
  final String defaultChannel;
}

class ServerSummary {
  const ServerSummary({
    required this.serverId,
    required this.gameBuild,
    required this.gameVersion,
    this.name,
    this.region,
    this.sync,
    this.branch,
  });

  factory ServerSummary.fromEntry(ServerIndex_Entry entry) => ServerSummary(
    serverId: entry.serverId,
    gameBuild: entry.gameBuild,
    gameVersion: entry.gameVersion,
    name: Map<String, String>.from(entry.name),
    region: entry.hasRegion() ? entry.region : null,
    sync: entry.hasSync() ? entry.sync : null,
    branch: entry.hasBranch() ? entry.branch : null,
  );

  final String serverId;
  final String gameBuild;
  final String gameVersion;
  final Map<String, String>? name;
  final String? region;
  final String? sync;
  final String? branch;

  /// Returns the display name for [locale], falling back to serverId.
  String displayName(String locale) => name?[locale] ?? serverId;
}

/// Aggregated data for the server selection step: server list plus per-server
/// blob content-hash→size maps so the UI can compute the deduplicated download
/// footprint across selected servers.
///
/// Blob maps are split by RRS resolution so the preview matches what
/// provisioning actually downloads up front ([blobsForServer]) versus what is
/// fetched lazily on first access ([lazyBlobsForServer]); `excluded` entries
/// are not counted at all.
class ServerSelectionData {
  ServerSelectionData({
    required this.servers,
    required this.blobsForServer,
    required this.lazyBlobsForServer,
    required this.snapshotHashForServer,
    required this.generationHash,
    this.failuresForServer = const {},
  });

  final IList<ServerSummary> servers;

  /// Per-server eager blobs: contentHash → size.
  final Map<String, Map<String, int>> blobsForServer;

  /// Per-server lazy blobs: contentHash → size.
  final Map<String, Map<String, int>> lazyBlobsForServer;

  /// Maps serverId → resource snapshot hash for the active generation.
  final Map<String, String> snapshotHashForServer;

  /// The channel-level generation hash for the active head.
  final String generationHash;

  /// Servers excluded from selection retain their failure and recovery metadata.
  final Map<String, GenerationNavError> failuresForServer;
}

/// Data source for the setup page's channel/server browser.
///
/// Uses the channel registry and server index from the generation chain.
class GenerationNavigationService {
  const GenerationNavigationService({required this.remoteCatalogService});

  final RemoteCatalogService remoteCatalogService;

  /// Fetches the available channels from remote.
  Future<Either<GenerationNavError, ChannelOverview>> fetchChannels() => _guard(() async {
    final result = await remoteCatalogService.fetchChannelRegistry();
    if (result.isLeft()) {
      return Left(GenerationNavError.fromCatalog(result.getLeft().toNullable()!));
    }
    final registry = result.getRight().toNullable()!;
    return Right(
      ChannelOverview(
        channels: registry.channels,
        // Registries predating the stable rollout carry no defaultChannel;
        // stable is the catch-up default, never the unvetted channel.
        defaultChannel: registry.active.isEmpty ? Channel.stable.value : registry.active,
      ),
    );
  });

  /// Fetches the server list for [channelName] from the current generation.
  Future<Either<GenerationNavError, IList<ServerSummary>>> fetchServers({
    required Channel channel,
    required String channelName,
  }) => _guard(() async {
    final headResult = await remoteCatalogService.fetchHeadMeta(channelName);
    if (headResult.isLeft()) {
      return Left(GenerationNavError.fromCatalog(headResult.getLeft().toNullable()!));
    }
    final generationHash = headResult.getRight().toNullable()!.generationHash;

    final serverResult = await remoteCatalogService.fetchServerIndex(generationHash);
    if (serverResult.isLeft()) {
      return Left(GenerationNavError.fromCatalog(serverResult.getLeft().toNullable()!));
    }
    final serverIndex = ServerIndex.fromBuffer(serverResult.getRight().toNullable()!);

    return Right(serverIndex.servers.map(ServerSummary.fromEntry).toIList());
  });

  /// Fetches the server list and per-server blob maps for [channelName].
  ///
  /// Fetches head metadata, server index, generation resources, and resource
  /// index protobufs for every unique snapshot hash in parallel. Each resource
  /// index is validated for the current platform and parsed into
  /// `{contentHash → size}` maps split by RRS resolution under [context], so
  /// the UI can union selected servers' blob sets and display the deduplicated
  /// up-front download total plus the lazy on-demand tail. Indexes rejected by
  /// the platform gate are treated like failed fetches (their servers are
  /// excluded from selection).
  Future<Either<GenerationNavError, ServerSelectionData>> fetchServerSelectionData({
    required Channel channel,
    required String channelName,
    required ResourceResolutionContext context,
  }) => _guard(() async {
    final headResult = await remoteCatalogService.fetchHeadMeta(channelName);
    if (headResult.isLeft()) {
      return Left(GenerationNavError.fromCatalog(headResult.getLeft().toNullable()!));
    }
    final generationHash = headResult.getRight().toNullable()!.generationHash;

    final serverResult = await remoteCatalogService.fetchServerIndex(generationHash);
    if (serverResult.isLeft()) {
      return Left(GenerationNavError.fromCatalog(serverResult.getLeft().toNullable()!));
    }
    final serverIndex = ServerIndex.fromBuffer(serverResult.getRight().toNullable()!);

    final genResourcesResult = await remoteCatalogService.fetchGenerationResources(generationHash);
    if (genResourcesResult.isLeft()) {
      return Left(GenerationNavError.fromCatalog(genResourcesResult.getLeft().toNullable()!));
    }
    final genResources = GenerationResources.fromBuffer(
      genResourcesResult.getRight().toNullable()!,
    );

    final serverToSnapshot = <String, String>{};
    for (final entry in genResources.entries) {
      serverToSnapshot[entry.serverId] = entry.snapshotHash;
    }

    final uniqueHashes = serverToSnapshot.values.where((hash) => hash.isNotEmpty).toSet();
    final snapshotBlobs = <String, Map<String, int>>{};
    final snapshotLazyBlobs = <String, Map<String, int>>{};
    final snapshotFailures = <String, GenerationNavError>{};

    final futures = <Future<void>>[];
    for (final hash in uniqueHashes) {
      futures.add(() async {
        final result = await remoteCatalogService.fetchResourceIndex(hash);
        result.match(
          (err) {
            snapshotFailures[hash] = GenerationNavError.fromCatalog(err);
            warning("Failed to fetch resource index for snapshot $hash: $err");
          },
          (bytes) {
            final ResourceIndex index;
            try {
              index = decodeResourceIndex(bytes);
            } on UnsupportedResourceIndexError catch (e) {
              warning("Unsupported resource index for snapshot $hash: $e");
              snapshotFailures[hash] = GenerationNavError(
                error: e.error,
                retryable: e.retryable,
                requiresAppUpdate: e.requiresAppUpdate,
              );
              return;
            } on InvalidProtocolBufferException catch (e, stackTrace) {
              warning("Invalid resource index for snapshot $hash: $e", stackTrace: stackTrace);
              snapshotFailures[hash] = _invalidIndex;
              return;
            }
            final eager = <String, int>{};
            final lazy = <String, int>{};
            for (final entry in index.entries) {
              final size = entry.size.toInt();
              switch (resolveResource(index, entry, context)) {
                case ResourceResolution.eager:
                  eager[entry.contentHash] = size;
                case ResourceResolution.lazy:
                  lazy[entry.contentHash] = size;
                case ResourceResolution.excluded:
                  break;
              }
            }
            snapshotBlobs[hash] = eager;
            snapshotLazyBlobs[hash] = lazy;
          },
        );
      }());
    }
    await Future.wait(futures);

    final blobsForServer = <String, Map<String, int>>{};
    final lazyBlobsForServer = <String, Map<String, int>>{};
    final skippedServers = <String>{};
    final failuresForServer = <String, GenerationNavError>{};
    for (final entry in genResources.entries) {
      final blobs = snapshotBlobs[entry.snapshotHash];
      if (blobs != null) {
        blobsForServer[entry.serverId] = blobs;
        lazyBlobsForServer[entry.serverId] = snapshotLazyBlobs[entry.snapshotHash] ?? {};
      } else {
        skippedServers.add(entry.serverId);
        failuresForServer[entry.serverId] = snapshotFailures[entry.snapshotHash] ?? _invalidIndex;
      }
    }

    for (final server in serverIndex.servers) {
      if (!serverToSnapshot.containsKey(server.serverId) ||
          serverToSnapshot[server.serverId]!.isEmpty) {
        skippedServers.add(server.serverId);
        failuresForServer[server.serverId] = _invalidIndex;
      }
    }

    if (skippedServers.isNotEmpty) {
      warning(
        "Servers with failed resource index fetch, excluded from selection: "
        "${skippedServers.join(", ")}",
      );
    }

    // A fully blocked selection must surface the actual failure and recovery.
    if (serverIndex.servers.isNotEmpty &&
        serverIndex.servers.every((entry) => skippedServers.contains(entry.serverId))) {
      return Left(failuresForServer[serverIndex.servers.first.serverId]!);
    }

    return Right(
      ServerSelectionData(
        servers: serverIndex.servers
            .map(ServerSummary.fromEntry)
            .where((s) => !skippedServers.contains(s.serverId))
            .toIList(),
        blobsForServer: blobsForServer,
        lazyBlobsForServer: lazyBlobsForServer,
        snapshotHashForServer: serverToSnapshot,
        generationHash: generationHash,
        failuresForServer: failuresForServer,
      ),
    );
  });

  static final _invalidIndex = GenerationNavError(
    error: Errors.generationNavigationSchema(),
    retryable: false,
  );

  Future<Either<GenerationNavError, T>> _guard<T>(
    Future<Either<GenerationNavError, T>> Function() operation,
  ) async {
    try {
      return await operation();
    } on InvalidProtocolBufferException catch (e, stackTrace) {
      warning("Invalid generation navigation data: $e", stackTrace: stackTrace);
      return Left(_invalidIndex);
    } catch (e, stackTrace) {
      warning("Unexpected generation navigation failure: $e", stackTrace: stackTrace);
      return Left(GenerationNavError(error: Errors.unexpected(), retryable: true));
    }
  }
}
