import "dart:async";
import "dart:convert";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/engine_availability.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/constant/resource_vocabulary.g.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/native/api/error.dart" as native_error;
import "package:eve_fit_assistant/native/api/output.dart" as native;
import "package:eve_fit_assistant/native/api/server.dart" as native_server;
import "package:eve_fit_assistant/storage/character/manager.dart";
import "package:eve_fit_assistant/storage/fit/compatibility.dart";
import "package:eve_fit_assistant/storage/fit/edit_action.dart";
import "package:eve_fit_assistant/storage/fit/history.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/persistence.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/resource_proxy.dart";
import "package:eve_fit_assistant/utils/riverpod.dart";
import "package:flutter/foundation.dart";
import "package:freezed_annotation/freezed_annotation.dart";
import "package:riverpod/riverpod.dart";
import "package:riverpod_annotation/riverpod_annotation.dart";

part "service.freezed.dart";
part "service.g.dart";

enum FitErrorMessageKey {
  fitLoadFailed,
  fitLoadMissing,
  fitSaveFailed,
  fitReadOnly,
  fitUnavailable,
  fitStatsUnavailable,
  fitCalculationsUnavailable,
}

String localizeFitErrorMessage(
  AppLocalizations l10n,
  FitErrorMessageKey key, {
  ErrorInfo? info,
  String locale = "en",
}) {
  if (info != null) return resolveErrorContent(info, locale: locale).short;
  return switch (key) {
    FitErrorMessageKey.fitLoadFailed => l10n.fitPageBrokenMessage,
    FitErrorMessageKey.fitLoadMissing => l10n.fitPageMissingMessage,
    FitErrorMessageKey.fitSaveFailed => l10n.fitPageSaveErrorMessage,
    FitErrorMessageKey.fitReadOnly => l10n.fitPageReadOnlyMessage,
    FitErrorMessageKey.fitUnavailable => l10n.fitPageBrokenMessage,
    FitErrorMessageKey.fitStatsUnavailable => l10n.fitPageStatsUnavailableMessage,
    FitErrorMessageKey.fitCalculationsUnavailable => l10n.fitPageStatsUnavailableMessage,
  };
}

ErrorInfo _nativeErrorInfo(native_error.NativeError error) {
  try {
    return ErrorInfo(
      id: error.id,
      tag: error.tag,
      attributes: Map<String, Object?>.from(jsonDecode(error.attributesJson) as Map),
    );
  } on Object {
    return ErrorInfo(id: error.id, tag: error.tag);
  }
}

@freezed
abstract class FitServiceStatus with _$FitServiceStatus {
  const factory FitServiceStatus.uninitialized() = _FitServiceStatusUninitialized;
  const factory FitServiceStatus.error({required FitErrorMessageKey messageKey}) =
      _FitServiceStatusError;
  const factory FitServiceStatus.syncing() = _FitServiceStatusSyncing;
  const factory FitServiceStatus.loaded({required DateTime lastSync}) = _FitServiceStatusLoaded;
}

@freezed
abstract class FitServiceState with _$FitServiceState {
  const factory FitServiceState.notInitialized() = _FitServiceStateNotInitialized;
  const factory FitServiceState.error({required FitErrorMessageKey messageKey}) =
      _FitServiceStateError;
  const factory FitServiceState.loaded({
    required FitServiceStatus status,
    required FitStorage fit,
  }) = _FitServiceStateLoaded;

  const FitServiceState._();
  bool get isInitialized => when(
    notInitialized: () => false,
    error: (messageKey) => false,
    loaded: (status, fit) => true,
  );
  bool get hasError => when(
    notInitialized: () => false,
    error: (messageKey) => true,
    loaded: (status, fit) => false,
  );
  FitErrorMessageKey? get errorMessageKey => when(
    notInitialized: () => null,
    error: (messageKey) => messageKey,
    loaded: (status, fit) => null,
  );
  FitStorage get fit => when(
    notInitialized: () {
      final stackTrace = StackTrace.current;
      error("Invalid fit service access: fit not initialized", stackTrace: stackTrace);
      throw StateError("Fit is unavailable.");
    },
    error: (messageKey) {
      final stackTrace = StackTrace.current;
      error("Invalid fit service access: ${messageKey.name}", stackTrace: stackTrace);
      throw StateError("Fit is unavailable.");
    },
    loaded: (status, fit) => fit,
  );
  FitServiceStatus get status => when(
    notInitialized: FitServiceStatus.uninitialized,
    error: (messageKey) => FitServiceStatus.error(messageKey: messageKey),
    loaded: (status, fit) => status,
  );
}

@riverpod
class Fit extends _$Fit {
  late String _fitId;
  FitStorage? _mountedFit;
  Future<void> _pendingSync = Future<void>.value();
  int _latestSyncRevision = 0;

  @override
  FitServiceState build(String fitId) {
    _fitId = fitId;
    ref.onDispose(_unmount);
    unawaited(Future(() => _mount(fitId)));
    return const FitServiceState.notInitialized();
  }

  Future<void> reload() => _mount(_fitId, reseedHistory: true);

  void _setLoadError(
    String fitId,
    FitErrorMessageKey messageKey,
    Object errorValue,
    StackTrace stackTrace,
  ) {
    error("Failed to load fit $fitId: $errorValue", stackTrace: stackTrace);
    ref.invalidate(fitHistoryProvider(fitId));
    state = FitServiceState.error(messageKey: messageKey);
  }

  Future<void> _loadFromDisk(
    String fitId, {
    required bool reseedHistory,
    required int revision,
  }) async {
    if (revision != _latestSyncRevision) return;
    if (state.isInitialized) {
      warning("Fit service already initialized, force loading");
    }
    state = const FitServiceState.notInitialized();
    _mountedFit = null;
    final store = ref.read(fitsDocStoreProvider);
    final fitKey = "$fitId.json";
    try {
      final text = await store.read(fitKey);
      if (text == null) {
        throw StateError("Fit file does not exist: $fitId");
      }
      final json = jsonDecode(text) as Map<String, dynamic>;
      final decodedFit = decodeFitStorage(json);
      final fit = pruneDynamicRegistry(decodedFit.fit);
      if (decodedFit.didMigrate) {
        try {
          await store.write(fitKey, jsonEncode(encodeFitStorage(fit)));
        } on Object catch (errorValue, stackTrace) {
          warning("Failed to rewrite migrated fit $fitId: $errorValue");
          debug(errorValue.toString(), stackTrace: stackTrace);
        }
      }
      if (revision != _latestSyncRevision) return;
      _mountedFit = fit;
      final history = ref.read(fitHistoryProvider(fitId));
      if (reseedHistory ||
          !history.isSeeded ||
          !fitContentEquals(history.entries[history.cursor].state, fit)) {
        ref.read(fitHistoryProvider(fitId).notifier).seed(fit);
      }
      state = FitServiceState.loaded(
        status: FitServiceStatus.loaded(lastSync: DateTime.now()),
        fit: fit,
      );
    } on Object catch (errorValue, stackTrace) {
      final exists = await store.exists(fitKey);
      final messageKey = exists
          ? FitErrorMessageKey.fitLoadFailed
          : FitErrorMessageKey.fitLoadMissing;
      if (revision != _latestSyncRevision) return;
      _setLoadError(fitId, messageKey, errorValue, stackTrace);
    }
  }

  Future<void> _syncToDisk(FitStorage fit, int revision) async {
    _mountedFit = fit;
    final store = ref.read(fitsDocStoreProvider);
    final text = jsonEncode(encodeFitStorage(fit));
    try {
      await store.write("${fit.metadata.fitId}.json", text);
      if (revision != _latestSyncRevision) return;
      state = FitServiceState.loaded(
        status: FitServiceStatus.loaded(lastSync: DateTime.now()),
        fit: fit,
      );
    } on Object catch (errorValue, stackTrace) {
      error("Failed to sync fit ${fit.metadata.fitId}: $errorValue", stackTrace: stackTrace);
      if (revision != _latestSyncRevision) return;
      state = FitServiceState.loaded(
        status: const FitServiceStatus.error(messageKey: FitErrorMessageKey.fitSaveFailed),
        fit: fit,
      );
    }
  }

  Future<void> _queueOperation(Future<void> Function(int revision) operation) {
    final revision = ++_latestSyncRevision;
    _pendingSync = _pendingSync
        .catchError((Object _, StackTrace _) {})
        .then((_) => operation(revision));
    return _pendingSync;
  }

  Future<void> _queueSync(FitStorage fit) =>
      _queueOperation((revision) => _syncToDisk(fit, revision));

  Future<void> _mount(String fitId, {bool reseedHistory = false}) => _queueOperation(
    (revision) => _loadFromDisk(fitId, reseedHistory: reseedHistory, revision: revision),
  );

  FitCheckoutCompatibility _compatibilityFor(FitStorage fit) {
    final checkoutId = ref.read(activeCheckoutIdProvider);
    final active = ref.read(activeCheckoutProvider);
    return checkFitCompatibility(
      fit.metadata,
      activeCheckoutId: checkoutId.match(() => "", (id) => id),
      activeServerId: active.match(() => "", (a) => a.serverId),
    );
  }

  void _unmount() {
    debug("Unmounting fit service");
    final fit = _mountedFit;
    if (fit == null) {
      debug("Fit service not initialized, skipping unmount");
      return;
    }
    try {
      final store = ref.read(fitsDocStoreProvider);
      final text = jsonEncode(encodeFitStorage(fit));
      unawaited(store.write("${fit.metadata.fitId}.json", text));
    } on Object catch (errorValue, stackTrace) {
      warning("Failed to persist fit ${fit.metadata.fitId} on unmount: $errorValue");
      debug(errorValue.toString(), stackTrace: stackTrace);
    }
  }

  FitStorage? _commit(FitStorage Function(FitStorage) transform) {
    if (!state.isInitialized) {
      error("Cannot update fit service: not initialized");
      return null;
    }
    final currentFit = state.fit;
    final compatibility = _compatibilityFor(currentFit);
    if (!compatibility.allowsEditing) {
      state = FitServiceState.loaded(
        status: const FitServiceStatus.error(messageKey: FitErrorMessageKey.fitReadOnly),
        fit: currentFit,
      );
      return null;
    }

    final active = ref.read(activeCheckoutProvider);
    final checkoutId = ref.read(activeCheckoutIdProvider);
    final updated = pruneDynamicRegistry(transform(currentFit));
    final fit = updated.copyWith(
      metadata: updated.metadata.copyWith(
        lastModified: DateTime.now().millisecondsSinceEpoch,
        checkoutRef: active.match(
          () => updated.metadata.checkoutRef,
          (a) =>
              CheckoutRef(checkoutId: checkoutId.match(() => "", (id) => id), serverId: a.serverId),
        ),
      ),
    );
    _mountedFit = fit;
    state = FitServiceState.loaded(status: const FitServiceStatus.syncing(), fit: fit);
    ref.read(fitRegistryManagerProvider.notifier).updateFit(fit.metadata);
    return fit;
  }

  /// Commits a UI-initiated edit and records it in the fit's history.
  ///
  /// [action] is required so every edit reachable from the UI carries a
  /// locale-independent descriptor; there is no generic fallback.
  Future<void> update({
    required FitEditAction action,
    required FitStorage Function(FitStorage) transform,
  }) async {
    final before = state.isInitialized ? state.fit : null;
    final fit = _commit(transform);
    if (fit == null) return;

    final history = ref.read(fitHistoryProvider(fit.metadata.fitId).notifier);
    if (before != null && !history.state.isSeeded) {
      history.seed(before);
    }
    history.record(action, fit);
    await _queueSync(fit);
  }

  /// Commits a history navigation target without recording a new entry.
  ///
  /// Only the history controller should invoke this.
  Future<bool> restore(FitStorage target) async {
    final fit = _commit((_) => target);
    if (fit == null) return false;

    if (!fitContentEquals(fit, target)) {
      error("Restored fit ${fit.metadata.fitId} does not match the requested content");
    }
    await _queueSync(fit);
    return true;
  }
}

@freezed
abstract class FitEmulatorState with _$FitEmulatorState {
  const factory FitEmulatorState.notInitialized() = _FitEmulatorStateNotInitialized;
  const factory FitEmulatorState.emulating({required native.Ship? previous}) =
      _FitEmulatorStateEmulating;
  const factory FitEmulatorState.error({
    required FitErrorMessageKey messageKey,
    required native.Ship? previous,
    ErrorInfo? errorInfo,
  }) = _FitEmulatorStateError;
  const factory FitEmulatorState.emulated({required native.Ship output}) =
      _FitEmulatorStateEmulated;

  const FitEmulatorState._();

  FitEmulatorState get emulating => switch (this) {
    _FitEmulatorStateEmulated(:final output) => _FitEmulatorStateEmulating(previous: output),
    _FitEmulatorStateEmulating(previous: final _) => this,
    _FitEmulatorStateError(:final previous) => _FitEmulatorStateEmulating(previous: previous),
    _ => const _FitEmulatorStateEmulating(previous: null),
  };

  bool get hasError => when(
    notInitialized: () => false,
    emulating: (previous) => false,
    error: (messageKey, previous, errorInfo) => true,
    emulated: (output) => false,
  );

  FitErrorMessageKey? get errorMessageKey => when(
    notInitialized: () => null,
    emulating: (previous) => null,
    error: (messageKey, previous, errorInfo) => messageKey,
    emulated: (output) => null,
  );

  ErrorInfo? get errorInfo => when(
    notInitialized: () => null,
    emulating: (previous) => null,
    error: (messageKey, previous, errorInfo) => errorInfo,
    emulated: (output) => null,
  );

  native.Ship? get emulated => when(
    notInitialized: () => null,
    emulating: (previous) => previous,
    error: (messageKey, previous, errorInfo) => previous,
    emulated: (output) => output,
  );
}

@riverpod
native.Ship? nativeEmulatedShip(Ref ref, String fitId) =>
    ref.watch(fitEmulatorServiceProvider(fitId).select((t) => t.emulated));

@riverpod
class FitEmulatorService extends _$FitEmulatorService {
  late String _fitId;
  int _emulationGeneration = 0;

  void _invalidatePendingEmulations() {
    _emulationGeneration++;
  }

  void _scheduleEmulationForCurrentFit() {
    final fitState = ref.read(fitProvider(_fitId));
    if (!fitState.isInitialized) return;
    final emulationGeneration = ++_emulationGeneration;
    unawaited(
      Future<void>(() async {
        if (!ref.mounted || _emulationGeneration != emulationGeneration) {
          return;
        }
        await emulate(fitState.fit, emulationGeneration: emulationGeneration);
      }),
    );
  }

  @override
  FitEmulatorState build(String fitId) {
    _fitId = fitId;
    ref
      ..onDispose(_invalidatePendingEmulations)
      // Register listener for subsequent changes. Do NOT synchronously call
      // `emulate` from the listener when `fireImmediately` would trigger it
      // during `build` (that can cause `state` to be mutated before the
      // notifier is fully initialized). Instead defer actual emulation to a
      // later event-loop task.
      ..listen<FitServiceState>(fitProvider(fitId), (prev, next) {
        if (prev == next) return;
        if (!next.isInitialized) {
          _invalidatePendingEmulations();
          state = next.hasError
              ? FitEmulatorState.error(
                  messageKey: next.errorMessageKey ?? FitErrorMessageKey.fitUnavailable,
                  previous: state.emulated,
                )
              : const FitEmulatorState.notInitialized();
          return;
        }
        _scheduleEmulationForCurrentFit();
      }, fireImmediately: true)
      ..listen<NativeFitEngineState>(nativeFitEngineServiceProvider, (prev, next) {
        if (prev == next) return;
        _scheduleEmulationForCurrentFit();
      })
      ..listen(repoCollectionProvider, (prev, next) {
        if (prev == next) return;
        _scheduleEmulationForCurrentFit();
      })
      ..listen(characterRegistryManagerProvider, (prev, next) {
        if (prev == next) return;
        _scheduleEmulationForCurrentFit();
      });

    return const FitEmulatorState.notInitialized();
  }

  Future<void> retry() async {
    final fitState = ref.read(fitProvider(_fitId));
    if (!fitState.isInitialized) return;
    _invalidatePendingEmulations();
    final emulationGeneration = _emulationGeneration;
    await emulate(fitState.fit, emulationGeneration: emulationGeneration);
  }

  Future<void> emulate(FitStorage fitStorage, {int? emulationGeneration}) async {
    final activeGeneration = emulationGeneration ?? ++_emulationGeneration;
    if (!ref.mounted || _emulationGeneration != activeGeneration) {
      return;
    }

    state = state.emulating;
    debug("Started emulating ${fitStorage.metadata.fitId}");
    try {
      final engineState = ref.read(nativeFitEngineServiceProvider);
      final engine = engineState.engineOrNull;
      if (engine == null) {
        final messageKey = engineState.errorMessageKey;
        if (messageKey == null) {
          debug(
            "Deferring emulation for ${fitStorage.metadata.fitId}: fit engine is still loading",
          );
          return;
        }
        warning("Failed to emulate ${fitStorage.metadata.fitId}: ${messageKey.name}");
        state = FitEmulatorState.error(
          messageKey: messageKey,
          previous: state.emulated,
          errorInfo: engineState.errorInfo,
        );
        return;
      }

      final collection = ref.read(repoCollectionProvider);
      if (collection == null) {
        debug(
          "Deferring emulation for ${fitStorage.metadata.fitId}: skill definitions are still loading",
        );
        return;
      }
      final availableSkillTypeIds = collection.getSkillTypeIds();

      final characterSkills = await ref
          .read(characterRegistryManagerProvider.notifier)
          .resolveCharacterSkills(fitStorage.body.characterId, availableSkillTypeIds);
      if (!ref.mounted || _emulationGeneration != activeGeneration) {
        return;
      }
      final nativeCompatible = convertToNative(
        fitStorage,
        characterSkills: characterSkills,
        implantSlots: implantSlotIndexMap(collection.slots.implantSlots),
      );
      final emulatedOutput = await engine.emulate(fit: nativeCompatible);
      if (!ref.mounted || _emulationGeneration != activeGeneration) {
        return;
      }
      state = FitEmulatorState.emulated(output: emulatedOutput);
      debug("Finished emulating ${fitStorage.metadata.fitId}");
    } on Object catch (errorValue, stackTrace) {
      if (!ref.mounted || _emulationGeneration != activeGeneration) {
        return;
      }
      error(
        "Failed to emulate fit ${fitStorage.metadata.fitId}: $errorValue",
        stackTrace: stackTrace,
      );
      state = FitEmulatorState.error(
        messageKey: FitErrorMessageKey.fitStatsUnavailable,
        previous: state.emulated,
      );
    }
  }
}

@freezed
abstract class NativeFitEngineState with _$NativeFitEngineState {
  const factory NativeFitEngineState.notInitialized() = _NativeFitEngineStateNotInitialized;
  const factory NativeFitEngineState.initializing() = _NativeFitEngineStateInitializing;
  const factory NativeFitEngineState.error({
    required FitErrorMessageKey messageKey,
    ErrorInfo? errorInfo,
  }) = _NativeFitEngineStateError;
  const factory NativeFitEngineState.initialized({required native_server.FitEngine engine}) =
      _NativeFitEngineStateInitialized;

  const NativeFitEngineState._();

  String get debugOnlyDisplayState => switch (this) {
    _NativeFitEngineStateInitialized(engine: final _) => "initialized",
    _NativeFitEngineStateInitializing() => "initializing",
    _NativeFitEngineStateError(:final messageKey) => "error: ${messageKey.name}",
    _NativeFitEngineStateNotInitialized() => "not initialized",
    _ => throw Exception("Unreachable"),
  };
  bool get isInitializing => this is _NativeFitEngineStateInitializing;
  FitErrorMessageKey? get errorMessageKey => switch (this) {
    _NativeFitEngineStateError(:final messageKey) => messageKey,
    _ => null,
  };
  ErrorInfo? get errorInfo => switch (this) {
    _NativeFitEngineStateError(:final errorInfo) => errorInfo,
    _ => null,
  };
  native_server.FitEngine? get engineOrNull => switch (this) {
    _NativeFitEngineStateInitialized(:final engine) => engine,
    _ => null,
  };
}

@riverpodSingleton
class NativeFitEngineService extends _$NativeFitEngineService {
  ResourceBlobProxy? _lastProxy;
  Future<void>? _pendingInit;

  void _scheduleInit(ResourceBlobProxy proxy) {
    unawaited(Future(() => _initializeFromProxy(proxy)));
  }

  static const _engineTypesId = "${kResourceIdScheme}static/native/types.pb2";
  static const _engineDogmaAttributesId = "${kResourceIdScheme}static/native/dogmaAttributes.pb2";
  static const _engineDogmaEffectsId = "${kResourceIdScheme}static/native/dogmaEffects.pb2";
  static const _engineTypeDogmaId = "${kResourceIdScheme}static/native/typeDogma.pb2";
  static const _engineBuffCollectionsId = "${kResourceIdScheme}static/native/dbuffcollections.pb2";

  /// Resolves the five engine `.pb2` files directly from the content-addressed
  /// blob store using a [ResourceBlobProxy], bypassing any filesystem tree.
  ///
  /// Native-only: [ResourceBlobProxy.resolvePath] returns `null` on web.
  static native_server.FitEnginePath _enginePathFromProxy(ResourceBlobProxy proxy) {
    String resolve(String resourceId) {
      final path = proxy.resolvePath(resourceId);
      if (path == null) {
        throw StateError("Engine resource not found in index: $resourceId");
      }
      return path;
    }

    return native_server.FitEnginePath(
      types: resolve(_engineTypesId),
      dogmaAttributes: resolve(_engineDogmaAttributesId),
      dogmaEffects: resolve(_engineDogmaEffectsId),
      typeDogma: resolve(_engineTypeDogmaId),
      buffCollections: resolve(_engineBuffCollectionsId),
    );
  }

  /// Reads the five engine `.pb2` blobs as bytes through the blob store.
  ///
  /// Web-only path: OPFS blobs have no native file path, so the bytes are
  /// handed to the engine via `FitEngineData.initBytes`.
  static Future<
    ({
      Uint8List types,
      Uint8List dogmaAttributes,
      Uint8List dogmaEffects,
      Uint8List typeDogma,
      Uint8List buffCollections,
    })
  >
  _engineBytesFromProxy(ResourceBlobProxy proxy) async {
    Future<Uint8List> read(String resourceId) async {
      final bytes = (await proxy.read(resourceId)).toNullable();
      if (bytes == null) {
        throw StateError("Engine resource not found in store: $resourceId");
      }
      return bytes;
    }

    return (
      types: await read(_engineTypesId),
      dogmaAttributes: await read(_engineDogmaAttributesId),
      dogmaEffects: await read(_engineDogmaEffectsId),
      typeDogma: await read(_engineTypeDogmaId),
      buffCollections: await read(_engineBuffCollectionsId),
    );
  }

  @override
  NativeFitEngineState build() {
    ref.listen(resourceBlobProxyProvider, (prev, next) {
      final proxy = next.value;
      if (proxy == null || identical(proxy, _lastProxy)) return;
      _lastProxy = proxy;
      _scheduleInit(proxy);
    }, weak: true);

    final proxy = ref.read(resourceBlobProxyProvider).value;
    if (proxy != null && !identical(proxy, _lastProxy)) {
      _lastProxy = proxy;
      _scheduleInit(proxy);
    }

    return const NativeFitEngineState.notInitialized();
  }

  Future<void> retry() async {
    final proxy = _lastProxy ?? ref.read(resourceBlobProxyProvider).value;
    if (proxy == null) return;
    _lastProxy = proxy;
    await _initializeFromProxy(proxy);
  }

  Future<void> _initializeFromProxy(ResourceBlobProxy proxy) async {
    if (!ref.mounted) return;
    if (_pendingInit != null) return _pendingInit!;

    final completer = Completer<void>();
    _pendingInit = completer.future;

    if (!NativeEngineAvailability.available) {
      // The bridge was never initialized (e.g. web without cross-origin
      // isolation or without the wasm bundle); booted without the native
      // engine by design. Do not touch FRB — every call would throw a
      // misleading "flutter_rust_bridge has not been initialized" error.
      debug("Native engine unavailable; skipping initialization from resource index.");
      state = const NativeFitEngineState.error(
        messageKey: FitErrorMessageKey.fitCalculationsUnavailable,
      );
      completer.complete();
      _pendingInit = null;
      return;
    }

    state = const NativeFitEngineState.initializing();
    try {
      final native_server.FitEngineData data;
      if (kIsWeb) {
        final bytes = await _engineBytesFromProxy(proxy);
        if (!ref.mounted) return;
        data = await native_server.FitEngineData.initBytes(
          types: bytes.types,
          dogmaAttributes: bytes.dogmaAttributes,
          dogmaEffects: bytes.dogmaEffects,
          typeDogma: bytes.typeDogma,
          buffCollections: bytes.buffCollections,
        );
      } else {
        final path = _enginePathFromProxy(proxy);
        if (!ref.mounted) return;
        data = await native_server.FitEngineData.init(path: path);
      }
      if (!ref.mounted) return;
      final engine = native_server.FitEngine(data: data);
      if (!ref.mounted) return;
      state = NativeFitEngineState.initialized(engine: engine);
      completer.complete();
    } on Object catch (errorValue, stackTrace) {
      if (!ref.mounted) return;
      error(
        "Failed to initialize native fit engine from resource index: $errorValue",
        stackTrace: stackTrace,
      );
      state = NativeFitEngineState.error(
        messageKey: FitErrorMessageKey.fitCalculationsUnavailable,
        errorInfo: errorValue is native_error.NativeError ? _nativeErrorInfo(errorValue) : null,
      );
      completer.complete();
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
      _pendingInit = null;
    }
  }
}
