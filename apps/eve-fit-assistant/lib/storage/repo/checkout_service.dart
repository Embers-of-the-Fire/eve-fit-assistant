import "dart:convert";
import "dart:typed_data";

import "package:efa_error/efa_error.dart";
import "package:efa_proto/checkout_reflog.pb.dart";
import "package:efa_proto/generation_resources.pb.dart";
import "package:efa_proto/resource_index.pb.dart";
import "package:efa_proto/server_history.pb.dart";
import "package:efa_proto/server_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/storage/fs/blob_store.dart";
import "package:eve_fit_assistant/storage/repo/assets.dart";
import "package:eve_fit_assistant/storage/repo/checkout_registry_service.dart";
import "package:eve_fit_assistant/storage/repo/diff.dart";
import "package:eve_fit_assistant/storage/repo/errors.dart";
import "package:eve_fit_assistant/storage/repo/hash.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_meta.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_registry.dart";
import "package:eve_fit_assistant/storage/repo/paths.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:eve_fit_assistant/storage/repo/resource_policy.dart";
import "package:eve_fit_assistant/storage/repo/resource_resolution.dart";
import "package:eve_fit_assistant/storage/repo/utils.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fpdart/fpdart.dart";
import "package:uuid/uuid.dart";

/// Manages the checkout lifecycle: creation, deletion, switching, reflog, and
/// resource fetch orchestration.
///
/// All local persistence goes through a [BlobStore], so every read/write is
/// asynchronous (OPFS on web is async-only).
class CheckoutService {
  const CheckoutService({
    required this.assetStore,
    required this.remoteCatalogService,
    required this.diffEngine,
    required this.checkoutRegistry,
    required this.resolutionContext,
  });

  final AssetStore assetStore;
  final RemoteCatalogService remoteCatalogService;
  final DiffEngine diffEngine;
  final CheckoutRegistryService checkoutRegistry;

  /// The RRS evaluation context (active app locale) captured when this
  /// service was built. Download decisions are resolved through the Resource
  /// Resolution Schema with this context — never from the server-stamped
  /// `download_policy` directly.
  final ResourceResolutionContext resolutionContext;

  BlobStore get _store => assetStore.store;

  // ── Checkout CRUD ──────────────────────────────────────────────────────────

  /// Creates a new checkout for [channel], [serverId], and [name].
  ///
  /// Returns the new checkout UUID.
  Future<Option<String>> createCheckout({
    required Channel channel,
    required String serverId,
    required IMap<String, String> name,
    required String generationHash,
    required String resourceSnapshotHash,
  }) async {
    final checkoutId = const Uuid().v4();
    final now = formatTimestamp(DateTime.now().toUtc());

    // Look up server metadata from the local server index
    String gameBuild = "";
    String gameVersion = "";
    String region = "";
    String sync = "";
    String branch = "";
    try {
      final siBytes = await _store.read(RepoPaths.channelServerIndexPath(channel.value));
      if (siBytes != null) {
        final si = ServerIndex.fromBuffer(siBytes);
        for (final entry in si.servers) {
          if (entry.serverId == serverId) {
            gameBuild = entry.gameBuild;
            gameVersion = entry.gameVersion;
            if (entry.hasRegion()) region = entry.region;
            if (entry.hasSync()) sync = entry.sync;
            if (entry.hasBranch()) branch = entry.branch;
            break;
          }
        }
      }
    } on Exception {
      // Best-effort: keep defaults if server index is unavailable
    }

    // Write checkout metadata
    final meta = CheckoutMeta(
      schemaVersion: 1,
      channel: channel.value,
      resourceSnapshotHash: resourceSnapshotHash,
      serverId: serverId,
      name: name,
      createdAt: now,
      gameBuild: gameBuild,
      gameVersion: gameVersion,
      region: region,
      sync: sync,
      branch: branch,
    );
    if (!await _writeCheckoutMeta(checkoutId, meta)) {
      warning("Failed to write checkout metadata for $checkoutId");
      return const None();
    }

    // Write initial reflog entry
    await _appendCheckoutReflog(checkoutId, "", resourceSnapshotHash, now);

    // Add to registry
    final entry = CheckoutRegistryEntry(
      channel: channel.value,
      serverId: serverId,
      resourceSnapshotHash: resourceSnapshotHash,
      name: name,
      createdAt: now,
      promotedAt: await _fetchPromotedAt(generationHash, serverId, resourceSnapshotHash),
    );
    await checkoutRegistry.addCheckout(checkoutId: checkoutId, entry: entry);

    return Some(checkoutId);
  }

  /// Deletes a checkout and its directory.
  Future<void> deleteCheckout(String checkoutId) async {
    await checkoutRegistry.removeCheckout(checkoutId);

    try {
      await _store.deleteTree("${RepoPaths.checkoutsPath}/$checkoutId");
    } catch (e, stackTrace) {
      warning("Failed to delete checkout directory $checkoutId", stackTrace: stackTrace);
    }
  }

  /// Reads a checkout's metadata.
  Future<Option<CheckoutMeta>> readCheckoutMeta(String checkoutId) async {
    final bytes = await _store.read(RepoPaths.checkoutMetaPath(checkoutId));
    if (bytes == null) return const None();
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      return Some(CheckoutMeta.fromJson(json));
    } on Exception catch (e, stackTrace) {
      warning("Failed to read checkout metadata $checkoutId", stackTrace: stackTrace);
      return const None();
    }
  }

  /// Reads a checkout's reflog.
  Future<Option<CheckoutReflog>> readCheckoutReflog(String checkoutId) async {
    final bytes = await _store.read(RepoPaths.checkoutReflogPath(checkoutId));
    if (bytes == null) return const None();
    try {
      return Some(CheckoutReflog.fromBuffer(bytes));
    } on Exception catch (e, stackTrace) {
      warning("Failed to read checkout reflog $checkoutId", stackTrace: stackTrace);
      return const None();
    }
  }

  /// Returns all resource snapshot hashes referenced by this checkout's reflog
  /// (historical and current).
  ///
  /// Static so it can be called from isolates without constructing the full
  /// service graph.
  static Future<Set<String>> collectReflogSnapshotHashes(BlobStore store, String checkoutId) async {
    final hashes = <String>{};

    final metaBytes = await store.read(RepoPaths.checkoutMetaPath(checkoutId));
    if (metaBytes != null) {
      try {
        final json = jsonDecode(utf8.decode(metaBytes)) as Map<String, dynamic>;
        hashes.add(CheckoutMeta.fromJson(json).resourceSnapshotHash);
      } on Exception {
        // best-effort
      }
    }

    final reflogBytes = await store.read(RepoPaths.checkoutReflogPath(checkoutId));
    if (reflogBytes != null) {
      try {
        final reflog = CheckoutReflog.fromBuffer(reflogBytes);
        for (final entry in reflog.entries) {
          if (entry.from.isNotEmpty) hashes.add(entry.from);
          if (entry.to.isNotEmpty) hashes.add(entry.to);
        }
      } on Exception {
        // best-effort
      }
    }

    return hashes;
  }

  // ── Resource Fetch Pipeline ────────────────────────────────────────────────

  /// Fetches the resource snapshot for the active checkout.
  ///
  /// Steps:
  /// 1. Check for remote generation update
  /// 2. If updated, fetch new generation data
  /// 3. Download changed blobs
  /// 4. Write new resource snapshot locally
  /// 5. Update channel metadata and checkout metadata
  Future<Option<String>> fetchResourcesForCheckout({
    required String checkoutId,
    required Channel channel,
    required String channelName,
  }) async {
    final result = await applyDataUpdate(
      checkoutId: checkoutId,
      channel: channel,
      channelName: channelName,
    );
    return result.fold((_) => const None(), Some.new);
  }

  /// Applies a data update to [checkoutId] and reports download progress.
  ///
  /// Returns the new resource snapshot hash on success, or an error message on
  /// failure. All mutations are performed inside this method; if any required
  /// fetch or write fails the method returns `Left` without touching the
  /// checkout pointer, registry, or channel head metadata.
  ///
  /// [targetSnapshotHash] pins the snapshot to apply (the cadence-resolved
  /// target from the update check); when null the channel head's snapshot is
  /// applied.
  Future<Either<RepoFailure, String>> applyDataUpdate({
    required String checkoutId,
    required Channel channel,
    required String channelName,
    String? targetSnapshotHash,
    void Function(int downloaded, int total)? onProgress,
  }) async {
    try {
      return await _applyDataUpdate(
        checkoutId: checkoutId,
        channel: channel,
        channelName: channelName,
        targetSnapshotHash: targetSnapshotHash,
        onProgress: onProgress,
      );
    } on UnsupportedResourceIndexError catch (error) {
      return Left(RepoErrors.failure(error.error, requiresAppUpdate: error.requiresAppUpdate));
    } catch (error, stackTrace) {
      warning("Checkout update failed: $error", stackTrace: stackTrace);
      return Left(RepoErrors.failure(Errors.unexpected(), canRetry: true));
    }
  }

  Future<Either<RepoFailure, String>> _applyDataUpdate({
    required String checkoutId,
    required Channel channel,
    required String channelName,
    String? targetSnapshotHash,
    void Function(int downloaded, int total)? onProgress,
  }) async {
    final meta = await readCheckoutMeta(checkoutId);
    if (meta.isNone()) return Left(RepoErrors.failure(RepoErrors.checkoutNotFound));
    final m = meta.toNullable()!;

    // 1. Fetch remote head.
    final headResult = await remoteCatalogService.fetchHeadMeta(channelName);
    if (headResult.isLeft()) {
      return Left(RepoErrors.catalogFailure(headResult.getLeft().toNullable()!));
    }
    final remoteHead = headResult.getRight().toNullable()!;
    final remoteLabel = Map<String, String>.from(remoteHead.label.unlock);

    final currentGenHash = await _readLocalGenerationHash(channelName);
    final isSameGeneration = currentGenHash == remoteHead.generationHash;
    final newGenerationHash = remoteHead.generationHash;

    String? newSnapshotHash;
    if (isSameGeneration) {
      final localGenResources = await _readLocalGenerationResources(channelName);
      if (localGenResources.isSome()) {
        for (final entry in localGenResources.toNullable()!.entries) {
          if (entry.serverId == m.serverId) {
            newSnapshotHash = entry.snapshotHash;
            break;
          }
        }
      }
    }

    if (newSnapshotHash == null) {
      final genResourcesBytes = await remoteCatalogService.fetchGenerationResources(
        newGenerationHash,
      );
      if (genResourcesBytes.isLeft()) {
        return Left(RepoErrors.catalogFailure(genResourcesBytes.getLeft().toNullable()!));
      }
      final genResources = GenerationResources.fromBuffer(
        genResourcesBytes.getRight().toNullable()!,
      );

      // Keep the local promoted history in step with the generation the head
      // moved to, so admission timestamps resolve locally afterwards.
      final historyBytes = await remoteCatalogService.fetchServerHistory(newGenerationHash);
      if (historyBytes.isRight()) {
        await _writeServerHistory(channelName, historyBytes.getRight().toNullable()!);
      }

      for (final entry in genResources.entries) {
        if (entry.serverId == m.serverId) {
          newSnapshotHash = entry.snapshotHash;
          break;
        }
      }
      if (newSnapshotHash == null) {
        return Left(RepoErrors.failure(RepoErrors.checkoutServerUnavailable));
      }
    }

    // A cadence-pinned target (slower tier) overrides the head snapshot.
    if (targetSnapshotHash != null) {
      newSnapshotHash = targetSnapshotHash;
    }

    // 3. Same snapshot: no diff to apply, but entries that became eager
    // after a locale change (this service is rebuilt with the new locale's
    // resolution context) may be missing locally. Reconcile eager entries
    // against the local blobs and download what is missing before reporting
    // success.
    if (newSnapshotHash == m.resourceSnapshotHash) {
      final ri = await assetStore.readResourceIndex(m.resourceSnapshotHash);
      // A missing or unparseable local index must not be treated as an empty
      // candidate list: reconciliation would trivially succeed while required
      // eager blobs remain absent.
      if (ri.isNone()) {
        return Left(RepoErrors.failure(RepoErrors.checkoutResourceIndexInvalid, canRetry: true));
      }
      final localIndex = ri.toNullable()!;
      final eagerEntries = localIndex.entries
          .where(
            (e) => resolveResource(localIndex, e, resolutionContext) == ResourceResolution.eager,
          )
          .toList();
      final reconciled = await _downloadMissingBlobs(
        candidates: [
          for (final e in eagerEntries)
            (resourceId: e.resourceId, contentHash: e.contentHash, size: e.size.toInt()),
        ],
        alreadySatisfied: 0,
        totalCount: eagerEntries.length,
        onProgress: onProgress,
      );
      if (reconciled != null) {
        return Left(reconciled);
      }
      await _updateAfterFetch(
        checkoutId,
        channelName,
        m,
        newGenerationHash,
        m.resourceSnapshotHash,
        label: remoteLabel,
      );
      return Right(m.resourceSnapshotHash);
    }

    // 4. Fetch the new ResourceIndex and collect the eager entries.
    final indexBytes = await remoteCatalogService.fetchResourceIndex(newSnapshotHash);
    if (indexBytes.isLeft()) {
      return Left(RepoErrors.catalogFailure(indexBytes.getLeft().toNullable()!));
    }
    final ResourceIndex newIndex;
    try {
      newIndex = decodeResourceIndex(indexBytes.getRight().toNullable()!);
    } on UnsupportedResourceIndexError catch (e) {
      return Left(RepoErrors.failure(e.error, requiresAppUpdate: e.requiresAppUpdate));
    }

    // Every eager entry goes through blob reconciliation, including entries
    // whose content hash is unchanged from the previous snapshot: an entry
    // may have become eager after a locale change (or its blob may have been
    // pruned) without its hash changing, and _downloadMissingBlobs only
    // verifies candidates. Entries resolving to lazy fetch on first access;
    // excluded entries never enter the download accounting.
    final entriesToDownload = <({String resourceId, String contentHash, int size})>[
      for (final entry in newIndex.entries)
        if (resolveResource(newIndex, entry, resolutionContext) == ResourceResolution.eager)
          (resourceId: entry.resourceId, contentHash: entry.contentHash, size: entry.size.toInt()),
    ];

    // Progress counts only eager entries — lazy entries are skipped and
    // excluded entries never enter the accounting; either would otherwise
    // leave the counter permanently short of the total.
    final totalCount = entriesToDownload.length;

    // 5. Download changed blobs with sliding-window concurrency.
    final downloaded = await _downloadMissingBlobs(
      candidates: entriesToDownload,
      alreadySatisfied: 0,
      totalCount: totalCount,
      onProgress: onProgress,
    );

    if (downloaded != null) {
      return Left(downloaded);
    }

    // 6. Fetch the canonical resource snapshot metadata and write the snapshot.
    final metaResult = await remoteCatalogService.fetchResourceSnapshotMeta(newSnapshotHash);
    if (metaResult.isLeft()) {
      return Left(RepoErrors.catalogFailure(metaResult.getLeft().toNullable()!));
    }
    final snapshotMeta = metaResult.getRight().toNullable()!;
    final localSnapshotHash = await assetStore.writeResourceSnapshot(
      meta: snapshotMeta,
      resourceIndex: newIndex,
    );

    // 7. Persist the new server index and update metadata.
    final serverIndexBytes = await remoteCatalogService.fetchServerIndex(newGenerationHash);
    if (serverIndexBytes.isLeft()) {
      return Left(RepoErrors.catalogFailure(serverIndexBytes.getLeft().toNullable()!));
    }
    await _writeServerIndex(channelName, serverIndexBytes.getRight().toNullable()!);

    await _updateAfterFetch(
      checkoutId,
      channelName,
      m,
      newGenerationHash,
      localSnapshotHash,
      label: remoteLabel,
    );

    return Right(localSnapshotHash);
  }

  // ── Revert ─────────────────────────────────────────────────────────────────

  /// Reverts a checkout to a previous resource snapshot.
  ///
  /// The target snapshot must have been previously fetched (present in reflog).
  /// Does NOT modify the reflog — it is an append-only history of fetch
  /// transitions, not user actions.
  Future<Option<String>> revertCheckoutTo(String checkoutId, String targetSnapshotHash) async {
    final meta = await readCheckoutMeta(checkoutId);
    if (meta.isNone()) return const None();

    final m = meta.toNullable()!;

    final updated = m.copyWith(resourceSnapshotHash: targetSnapshotHash);
    if (!await _writeCheckoutMeta(checkoutId, updated)) {
      return const None();
    }

    // Update registry entry
    final registry = checkoutRegistry.readRegistry();
    if (registry.isSome()) {
      final r = registry.toNullable()!;
      final existing = r.checkouts[checkoutId];
      if (existing != null) {
        final updatedEntry = existing.copyWith(
          resourceSnapshotHash: targetSnapshotHash,
          promotedAt: await _readPromotedAt(existing.channel, targetSnapshotHash),
        );
        await checkoutRegistry.writeRegistry(
          r.copyWith(checkouts: r.checkouts.add(checkoutId, updatedEntry)),
        );
      }
    }

    return Some(targetSnapshotHash);
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  /// Ensures the blobs for [candidates] exist locally, downloading the missing
  /// ones with sliding-window concurrency.
  ///
  /// [alreadySatisfied] seeds the progress counter with eager entries that
  /// need no reconciliation; [totalCount] is the eager-entry denominator
  /// reported to [onProgress].
  ///
  /// Returns true when every candidate blob is present locally afterwards.
  Future<RepoFailure?> _downloadMissingBlobs({
    required List<({String resourceId, String contentHash, int size})> candidates,
    required int alreadySatisfied,
    required int totalCount,
    void Function(int downloaded, int total)? onProgress,
  }) async {
    var downloadedCount = alreadySatisfied;

    // Entries whose blobs are already in the store count as downloaded
    // immediately. Pre-build identHash and blob path once per entry.
    final actualToDownload =
        <({String resourceId, String contentHash, String identHash, String blobPath, int size})>[];
    for (final dl in candidates) {
      final ihash = RepoHash.hashIdent(dl.resourceId);
      if (await assetStore.blobExists(ihash, dl.contentHash)) {
        downloadedCount++;
      } else {
        actualToDownload.add((
          resourceId: dl.resourceId,
          contentHash: dl.contentHash,
          identHash: ihash,
          blobPath: RepoPaths.blobPath(ihash, dl.contentHash),
          size: dl.size,
        ));
      }
    }

    actualToDownload.sort((a, b) => b.size.compareTo(a.size));
    onProgress?.call(downloadedCount, totalCount);

    const blobConcurrency = kBlobDownloadConcurrency;

    var nextIdx = 0;
    var completedFromDownload = 0;
    RepoFailure? downloadError;
    var lastProgressMs = 0;
    const throttleMs = 200;

    void maybeProgress() {
      final now = DateTime.now().millisecondsSinceEpoch;
      final current = downloadedCount + completedFromDownload;
      if (now - lastProgressMs >= throttleMs || current >= totalCount) {
        onProgress?.call(current, totalCount);
        lastProgressMs = now;
      }
    }

    if (actualToDownload.isNotEmpty) {
      Future<void> downloadNext() async {
        int idx;
        while ((idx = nextIdx++) < actualToDownload.length) {
          final dl = actualToDownload[idx];
          final blobResult = await remoteCatalogService.fetchBlob(dl.identHash, dl.contentHash);

          if (blobResult.isRight()) {
            try {
              await assetStore.writeBlobUncheckedAt(
                dl.blobPath,
                blobResult.getRight().toNullable()!,
              );
            } catch (e, stackTrace) {
              warning("Failed to write blob ${dl.blobPath}", stackTrace: stackTrace);
              downloadError ??= RepoErrors.failure(
                RepoErrors.checkoutUpdateDownloadFailed,
                canRetry: true,
              );
              return;
            }
            completedFromDownload++;
            maybeProgress();
          } else {
            downloadError ??= RepoErrors.catalogFailure(blobResult.getLeft().toNullable()!);
            return;
          }
        }
      }

      final tasks = <Future<void>>[
        for (var i = 0; i < blobConcurrency.clamp(1, actualToDownload.length); i++) downloadNext(),
      ];
      await Future.wait(tasks);

      // Final progress emit after all workers finish.
      onProgress?.call(downloadedCount + completedFromDownload, totalCount);
    }

    return downloadError;
  }

  Future<bool> _writeCheckoutMeta(String checkoutId, CheckoutMeta meta) async {
    try {
      await _store.write(
        RepoPaths.checkoutMetaPath(checkoutId),
        Uint8List.fromList(utf8.encode(jsonEncode(meta.toJson()))),
      );
      return true;
    } catch (e, stackTrace) {
      warning("Failed to write checkout meta $checkoutId", stackTrace: stackTrace);
      return false;
    }
  }

  Future<void> _appendCheckoutReflog(
    String checkoutId,
    String fromSnapshotHash,
    String toSnapshotHash,
    String timestamp,
  ) async {
    final existing = (await readCheckoutReflog(
      checkoutId,
    )).getOrElse(() => CheckoutReflog(schemaVersion: 1));

    final entry = CheckoutReflog_Entry()
      ..from = fromSnapshotHash
      ..to = toSnapshotHash
      ..timestamp = timestamp;

    final updated = existing.deepCopy()..entries.add(entry);

    try {
      await _store.write(RepoPaths.checkoutReflogPath(checkoutId), updated.writeToBuffer());
    } catch (e, stackTrace) {
      warning("Failed to write checkout reflog $checkoutId", stackTrace: stackTrace);
    }
  }

  Future<String?> _readLocalGenerationHash(String channelName) async {
    final bytes = await _store.read(RepoPaths.channelHeadMetaPath(channelName));
    if (bytes == null) return null;
    try {
      final json = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      return json["generationHash"] as String?;
    } on Exception {
      return null;
    }
  }

  Future<Option<GenerationResources>> _readLocalGenerationResources(String channelName) async {
    final bytes = await _store.read(RepoPaths.channelResourcesPath(channelName));
    if (bytes == null) return const None();
    try {
      return Some(GenerationResources.fromBuffer(bytes));
    } on Exception {
      return const None();
    }
  }

  Future<void> _writeServerIndex(String channelName, Uint8List bytes) async {
    try {
      await _store.write(RepoPaths.channelServerIndexPath(channelName), bytes);
    } catch (e, stackTrace) {
      warning("Failed to write server index for $channelName", stackTrace: stackTrace);
    }
  }

  Future<void> _writeServerHistory(String channelName, Uint8List bytes) async {
    try {
      await _store.write(RepoPaths.channelHistoryPath(channelName), bytes);
    } catch (e, stackTrace) {
      warning("Failed to write server history for $channelName", stackTrace: stackTrace);
    }
  }

  /// The admission timestamp of [snapshotHash] in the locally cached channel
  /// history, or null when unknown (history absent, hash not listed).
  Future<String?> _readPromotedAt(String channelName, String snapshotHash) async {
    try {
      final bytes = await _store.read(RepoPaths.channelHistoryPath(channelName));
      if (bytes == null) return null;
      final history = ServerHistory.fromBuffer(bytes);
      for (final server in history.servers) {
        for (final snap in server.snapshots) {
          if (snap.snapshotHash == snapshotHash) return snap.timestamp;
        }
      }
    } on Exception {
      // best-effort
    }
    return null;
  }

  /// The admission timestamp of [snapshotHash] per the remote history of
  /// [generationHash]. Best-effort: null on any fetch/parse failure.
  Future<String?> _fetchPromotedAt(
    String generationHash,
    String serverId,
    String snapshotHash,
  ) async {
    final result = await remoteCatalogService.fetchServerHistory(generationHash);
    if (result.isLeft()) return null;
    try {
      final history = ServerHistory.fromBuffer(result.getRight().toNullable()!);
      for (final server in history.servers) {
        if (server.serverId != serverId) continue;
        for (final snap in server.snapshots) {
          if (snap.snapshotHash == snapshotHash) return snap.timestamp;
        }
      }
    } on Exception {
      // best-effort
    }
    return null;
  }

  Future<void> _updateAfterFetch(
    String checkoutId,
    String channelName,
    CheckoutMeta oldMeta,
    String newGenerationHash,
    String newSnapshotHash, {
    Map<String, String>? label,
  }) async {
    final now = formatTimestamp(DateTime.now().toUtc());

    // Update channel head metadata
    await _writeChannelHeadMeta(channelName, newGenerationHash, now, label: label);

    // Update checkout metadata
    final updatedMeta = oldMeta.copyWith(resourceSnapshotHash: newSnapshotHash);
    await _writeCheckoutMeta(checkoutId, updatedMeta);

    // Append reflog entry
    await _appendCheckoutReflog(checkoutId, oldMeta.resourceSnapshotHash, newSnapshotHash, now);

    // Update registry
    final registry = checkoutRegistry.readRegistry();
    if (registry.isSome()) {
      final r = registry.toNullable()!;
      final existing = r.checkouts[checkoutId];
      if (existing != null) {
        final updatedEntry = existing.copyWith(
          resourceSnapshotHash: newSnapshotHash,
          promotedAt: await _readPromotedAt(channelName, newSnapshotHash),
        );
        await checkoutRegistry.writeRegistry(
          r.copyWith(checkouts: r.checkouts.add(checkoutId, updatedEntry)),
        );
      }
    }
  }

  Future<void> _writeChannelHeadMeta(
    String channelName,
    String generationHash,
    String updatedAt, {
    Map<String, String>? label,
  }) async {
    final json = <String, dynamic>{
      "schemaVersion": 1,
      "generationHash": generationHash,
      "updatedAt": updatedAt,
    };
    if (label != null && label.isNotEmpty) {
      json["label"] = label;
    }
    try {
      await _store.write(
        RepoPaths.channelHeadMetaPath(channelName),
        Uint8List.fromList(utf8.encode(jsonEncode(json))),
      );
    } catch (e, stackTrace) {
      warning("Failed to write channel head meta for $channelName", stackTrace: stackTrace);
    }
  }
}
