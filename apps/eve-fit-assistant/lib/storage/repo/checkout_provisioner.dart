import "dart:async";

import "package:efa_error/efa_error.dart";
import "package:efa_proto/resource_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/storage/repo/assets.dart";
import "package:eve_fit_assistant/storage/repo/checkout_service.dart";
import "package:eve_fit_assistant/storage/repo/paths.dart";
import "package:eve_fit_assistant/storage/repo/provisioning.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:eve_fit_assistant/storage/repo/resource_policy.dart";
import "package:eve_fit_assistant/storage/repo/resource_resolution.dart";
import "package:eve_fit_assistant/storage/repo/utils.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:protobuf/protobuf.dart" show InvalidProtocolBufferException;

// ── State machine ────────────────────────────────────────────────────────────

sealed class ProvisionerState {
  const ProvisionerState();
}

class ProvisionerPreparing extends ProvisionerState {
  const ProvisionerPreparing({this.totalBlobs = 0, this.cachedBlobs = 0});

  final int totalBlobs;
  final int cachedBlobs;
}

class ProvisionerDownloading extends ProvisionerState {
  const ProvisionerDownloading({
    required this.downloaded,
    required this.total,
    this.failedCount = 0,
    this.currentResourceId,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.elapsedSeconds = 0,
    this.filesPerSecond = 0,
    this.bytesPerSecond = 0,
  });

  final int downloaded;
  final int total;
  final int failedCount;
  final String? currentResourceId;
  final int downloadedBytes;
  final int totalBytes;
  final double elapsedSeconds;
  final double filesPerSecond;
  final double bytesPerSecond;

  /// Byte-based completion fraction; falls back to file counts when byte
  /// totals are unknown.
  double get progress =>
      totalBytes > 0 ? downloadedBytes / totalBytes : (total > 0 ? downloaded / total : 0);
}

class ProvisionerFinalizing extends ProvisionerState {
  const ProvisionerFinalizing();
}

class ProvisionerComplete extends ProvisionerState {
  const ProvisionerComplete({
    required this.checkoutId,
    required this.resourceSnapshotHash,
    this.failedBlobs = const IList.empty(),
  });

  final String checkoutId;
  final String resourceSnapshotHash;
  final IList<String> failedBlobs;

  ErrorInfo? get warning =>
      failedBlobs.isEmpty ? null : Errors.provisioningBlobsIncomplete(count: failedBlobs.length);
}

class ProvisionerFatal extends ProvisionerState {
  const ProvisionerFatal({
    required this.error,
    required this.retryable,
    this.requiresAppUpdate = false,
  });

  final ErrorInfo error;
  final bool retryable;
  final bool requiresAppUpdate;
}

// ── Provisioner ──────────────────────────────────────────────────────────────

/// Orchestrates checkout creation with progress reporting.
///
/// Downloads resource blobs, writes the resource snapshot, creates the checkout,
/// and emits [ProvisionerState] events on [state] for UI consumption.
///
/// Usage:
/// ```dart
/// final provisioner = CheckoutProvisioner(
///   remoteCatalog: ...,
///   assetStore: ...,
///   checkoutService: ...,
/// );
///
/// provisioner.configure(
///   channel: Channel.testing,
///   channelName: "testing",
///   serverId: "tranquility",
///   name: IMap({"en": "Tranquility"}),
///   generationHash: "abc123",
///   resourceSnapshotHash: "def456",
///   context: const ResourceResolutionContext(locale: "en"),
/// );
///
/// provisioner.state.listen((s) => print(s));
/// await provisioner.execute();
/// ```
class CheckoutProvisioner {
  CheckoutProvisioner({
    required this.remoteCatalog,
    required this.assetStore,
    required this.checkoutService,
  });

  final RemoteCatalogService remoteCatalog;
  final AssetStore assetStore;
  final CheckoutService checkoutService;

  final _stateController = StreamController<ProvisionerState>.broadcast(sync: true);

  /// Stream of provisioning state events.
  Stream<ProvisionerState> get state => _stateController.stream;

  Channel? _channel;
  String? _channelName;
  String? _serverId;
  IMap<String, String>? _name;
  String? _generationHash;
  String? _resourceSnapshotHash;
  ResourceResolutionContext? _resolutionContext;
  bool _cancelled = false;
  Timer? _progressTimer;

  /// Sets the parameters for the next [execute] call.
  ///
  /// [context] is the RRS evaluation context (the active app locale); it
  /// decides which entries of the resource index are provisioned eagerly.
  void configure({
    required Channel channel,
    required String channelName,
    required String serverId,
    required IMap<String, String> name,
    required String generationHash,
    required String resourceSnapshotHash,
    required ResourceResolutionContext context,
  }) {
    _channel = channel;
    _channelName = channelName;
    _serverId = serverId;
    _name = name;
    _generationHash = generationHash;
    _resourceSnapshotHash = resourceSnapshotHash;
    _resolutionContext = context;
    _cancelled = false;
  }

  /// Runs the provisioning pipeline: fetch index → download blobs → write
  /// snapshot → create checkout. Emits state events on [state] throughout.
  ///
  /// Safe to call at most once per [configure]; re-configure before re-executing.
  Future<void> execute() async {
    try {
      await _execute();
    } catch (e, stackTrace) {
      warning("Checkout provisioning failed: $e", stackTrace: stackTrace);
      if (!_cancelled) {
        _emit(ProvisionerFatal(error: Errors.unexpected(), retryable: true));
      }
    }
  }

  Future<void> _execute() async {
    final channel = _channel;
    final channelName = _channelName;
    final serverId = _serverId;
    final name = _name;
    final generationHash = _generationHash;
    final resourceSnapshotHash = _resourceSnapshotHash;
    final resolutionContext = _resolutionContext;

    if (channel == null ||
        channelName == null ||
        serverId == null ||
        name == null ||
        generationHash == null ||
        resourceSnapshotHash == null ||
        resolutionContext == null) {
      warning("Checkout provisioner executed without configuration");
      _emit(ProvisionerFatal(error: Errors.unexpected(), retryable: false));
      return;
    }

    _cancelled = false;

    // 1. Fetch ResourceIndex
    _emit(const ProvisionerPreparing());

    final indexResult = await remoteCatalog.fetchResourceIndex(resourceSnapshotHash);
    if (_cancelled) return;
    if (indexResult.isLeft()) {
      final err = indexResult.getLeft().toNullable()!;
      if (!err.cancelled) {
        _emit(ProvisionerFatal(error: err.error, retryable: err.retryable));
      }
      return;
    }

    final ResourceIndex resourceIndex;
    try {
      resourceIndex = decodeResourceIndex(indexResult.getRight().toNullable()!);
    } on UnsupportedResourceIndexError catch (e) {
      _emit(
        ProvisionerFatal(
          error: e.error,
          retryable: e.retryable,
          requiresAppUpdate: e.requiresAppUpdate,
        ),
      );
      return;
    } on InvalidProtocolBufferException catch (e, stackTrace) {
      warning("Invalid provisioning resource index: $e", stackTrace: stackTrace);
      _emit(ProvisionerFatal(error: Errors.provisioningIndexInvalid(), retryable: false));
      return;
    }

    // 2. Partition cached vs. to-download via the shared resolution-aware
    // work list: entries resolving to lazy are skipped and fetched on first
    // access; excluded entries are never listed.
    final workList = await computeEagerWorkList(assetStore, [
      resourceIndex,
    ], context: resolutionContext);
    final toDownload = workList.toDownload;
    final cachedCount = workList.cachedCount;
    final cachedBytes = workList.cachedBytes;
    final totalBytes = workList.totalBytes;
    final totalEntries = workList.totalEntries;

    if (_cancelled) return;

    _emit(ProvisionerPreparing(totalBlobs: totalEntries, cachedBlobs: cachedCount));

    // 3. Download missing blobs with sliding-window concurrency.
    const blobConcurrency = kBlobDownloadConcurrency;
    var downloaded = cachedCount;
    final failedBlobs = <String>[];
    final tracker = BlobTransferTracker(totalBytes: totalBytes, initialCompletedBytes: cachedBytes);

    if (toDownload.isEmpty) {
      _emit(
        ProvisionerDownloading(
          downloaded: downloaded,
          total: totalEntries,
          downloadedBytes: totalBytes,
          totalBytes: totalBytes,
        ),
      );
    }

    var nextIdx = 0;
    var lastEmitMs = 0;
    const throttleMs = 200;
    final stopwatch = Stopwatch();

    void maybeEmit({bool force = false}) {
      if (_cancelled) return;
      final now = stopwatch.elapsedMilliseconds;
      if (!force && now - lastEmitMs < throttleMs && downloaded < totalEntries) return;
      lastEmitMs = now;
      final elapsed = stopwatch.elapsedMilliseconds / 1000.0;
      final fps = elapsed > 0 ? (downloaded - cachedCount).toDouble() / elapsed : 0.0;
      _emit(
        ProvisionerDownloading(
          downloaded: downloaded,
          total: totalEntries,
          failedCount: failedBlobs.length,
          downloadedBytes: tracker.transferredBytes,
          totalBytes: tracker.totalBytes,
          elapsedSeconds: elapsed,
          filesPerSecond: fps,
          bytesPerSecond: tracker.bytesPerSecond,
        ),
      );
    }

    if (toDownload.isNotEmpty) {
      stopwatch.start();
      // Periodic re-emit so the progress bar keeps moving and the reported
      // speed decays honestly while all workers are busy on large blobs.
      _progressTimer = Timer.periodic(
        const Duration(milliseconds: 500),
        (_) => maybeEmit(force: true),
      );

      Future<void> downloadNext() async {
        int idx;
        while ((idx = nextIdx++) < toDownload.length) {
          if (_cancelled) return;

          final dl = toDownload[idx];
          final entry = dl.entry;
          final identHash = dl.identHash;
          final blobPath = dl.blobPath;

          final blobResult = await remoteCatalog.fetchBlob(
            identHash,
            entry.contentHash,
            onReceiveProgress: (received, _) {
              tracker.blobProgress(idx, received);
              maybeEmit();
            },
          );
          if (blobResult.isRight()) {
            try {
              await assetStore.writeBlobUncheckedAt(blobPath, blobResult.getRight().toNullable()!);
              downloaded++;
              tracker.blobComplete(idx, entry.size.toInt());
            } catch (e, stackTrace) {
              warning("Failed to write blob: ${entry.resourceId}: $e", stackTrace: stackTrace);
              tracker.blobAborted(idx);
              failedBlobs.add(entry.resourceId);
            }
          } else {
            tracker.blobAborted(idx);
            failedBlobs.add(entry.resourceId);
            warning("Failed to fetch blob: ${entry.resourceId}");
          }

          maybeEmit();
        }
      }

      final tasks = <Future<void>>[
        for (var i = 0; i < blobConcurrency.clamp(1, toDownload.length); i++) downloadNext(),
      ];
      try {
        await Future.wait(tasks);
      } finally {
        _progressTimer?.cancel();
        _progressTimer = null;
        stopwatch.stop();
      }
    }

    // Final emit after all workers finish (ensures 100% shown).
    if (toDownload.isNotEmpty) {
      maybeEmit(force: true);
    }

    if (_cancelled) return;

    // 4. Fetch and persist server index so checkout creation can read metadata
    await _persistServerIndex(generationHash, channelName, channel);

    if (_cancelled) return;

    // 5. Write resource snapshot
    _emit(const ProvisionerFinalizing());

    final metaResult = await remoteCatalog.fetchResourceSnapshotMeta(resourceSnapshotHash);
    if (metaResult.isLeft()) {
      final err = metaResult.getLeft().toNullable()!;
      if (!err.cancelled) {
        _emit(ProvisionerFatal(error: err.error, retryable: err.retryable));
      }
      return;
    }
    final localSnapshotHash = await assetStore.writeResourceSnapshot(
      meta: metaResult.getRight().toNullable()!,
      resourceIndex: resourceIndex,
    );

    if (_cancelled) return;

    // 6. Create checkout
    final result = await checkoutService.createCheckout(
      channel: channel,
      serverId: serverId,
      name: name,
      generationHash: generationHash,
      resourceSnapshotHash: localSnapshotHash,
    );

    if (result.isNone()) {
      _emit(ProvisionerFatal(error: Errors.provisioningCheckoutFailed(), retryable: false));
      return;
    }

    _emit(
      ProvisionerComplete(
        checkoutId: result.toNullable()!,
        resourceSnapshotHash: localSnapshotHash,
        failedBlobs: failedBlobs.toIList(),
      ),
    );
  }

  /// Cancels an in-progress [execute] call. The pipeline will stop before the
  /// next phase boundary — no partial checkout is created.
  void cancel() {
    _cancelled = true;
    _progressTimer?.cancel();
    _progressTimer = null;
  }

  /// Disposes the underlying stream controller.
  void dispose() {
    _progressTimer?.cancel();
    _progressTimer = null;
    unawaited(_stateController.close());
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  void _emit(ProvisionerState s) {
    if (!_stateController.isClosed) {
      _stateController.add(s);
    }
  }

  /// Fetches the server index protobuf and writes it to the store so
  /// [CheckoutService.createCheckout] can read server metadata.
  Future<void> _persistServerIndex(
    String generationHash,
    String channelName,
    Channel channel,
  ) async {
    final path = RepoPaths.channelServerIndexPath(channel.value);

    // Skip if already present (from a prior sync)
    if (await assetStore.store.exists(path)) return;

    final result = await remoteCatalog.fetchServerIndex(generationHash);
    if (result.isLeft()) return;

    try {
      await assetStore.store.write(path, result.getRight().toNullable()!);
    } catch (e, stackTrace) {
      warning("Failed to write server index for $channelName: $e", stackTrace: stackTrace);
    }
  }
}
