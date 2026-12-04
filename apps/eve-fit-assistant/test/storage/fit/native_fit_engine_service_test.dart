@TestOn("vm")
library;

import "dart:io";

import "package:efa_error/efa_error.dart";
import "package:efa_proto/resource_index.pb.dart";
import "package:eve_fit_assistant/config/engine_availability.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/native/api/error.dart" as native_error;
import "package:eve_fit_assistant/native/api/output.dart" as native_output;
import "package:eve_fit_assistant/native/api/server.dart" as native_server;
import "package:eve_fit_assistant/native/api/storage.dart" as native_storage;
import "package:eve_fit_assistant/native/frb_generated.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/repo/assets.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/resource_proxy.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart";
import "package:flutter_test/flutter_test.dart";
import "package:riverpod/riverpod.dart";

// ── Stubs for FRB types ─────────────────────────────────────────────────────────

class _StubFitEngineData implements native_server.FitEngineData {
  @override
  void dispose() {}

  @override
  bool get isDisposed => false;

  @override
  native_server.FitEngineData share() => this;

  @override
  Future<List<native_server.DogmaAttributeValue>> getDogmaAttributes({required int typeId}) =>
      Future.value(const []);
}

class _StubFitEngine implements native_server.FitEngine {
  @override
  void dispose() {}

  @override
  bool get isDisposed => false;

  @override
  native_server.FitEngineData shareData() => _StubFitEngineData();

  @override
  Future<native_output.Ship> emulate({required native_storage.FitStorage fit}) =>
      throw UnimplementedError();
}

class _StubRustLibApi extends RustLibApi {
  /// When set, engine initialization fails with this error instead of
  /// returning a stub database, mimicking the FRB `Result<_, NativeError>`
  /// error channel.
  Exception? engineInitError;

  // Members not overridden below (e.g. the chat API, which this suite never
  // touches) fall through to this forwarder so adding new bridge functions
  // does not break the stub.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<native_server.FitEngineData> crateApiServerFitEngineDataInit({
    required native_server.FitEnginePath path,
  }) async {
    final error = engineInitError;
    if (error != null) throw error;
    return _StubFitEngineData();
  }

  @override
  Future<native_server.FitEngineData> crateApiServerFitEngineDataInitBytes({
    required List<int> types,
    required List<int> dogmaAttributes,
    required List<int> dogmaEffects,
    required List<int> typeDogma,
    required List<int> buffCollections,
  }) async => _StubFitEngineData();

  @override
  native_server.FitEnginePath crateApiServerFitEnginePathFromFiles({
    required String types,
    required String dogmaAttributes,
    required String dogmaEffects,
    required String typeDogma,
    required String buffCollections,
  }) => native_server.FitEnginePath(
    types: types,
    dogmaAttributes: dogmaAttributes,
    dogmaEffects: dogmaEffects,
    typeDogma: typeDogma,
    buffCollections: buffCollections,
  );

  @override
  native_server.FitEnginePath crateApiServerFitEnginePathFromRoot({required String root}) =>
      native_server.FitEnginePath(
        types: "$root/types.pb2",
        dogmaAttributes: "$root/dogmaAttributes.pb2",
        dogmaEffects: "$root/dogmaEffects.pb2",
        typeDogma: "$root/typeDogma.pb2",
        buffCollections: "$root/dbuffcollections.pb2",
      );

  @override
  native_server.FitEngine crateApiServerFitEngineNew({required native_server.FitEngineData data}) =>
      _StubFitEngine();

  @override
  Future<native_output.Ship> crateApiServerFitEngineEmulate({
    required native_server.FitEngine that,
    required native_storage.FitStorage fit,
  }) => throw UnimplementedError();

  @override
  native_storage.FitStorage crateApiStorageFitStorageNew({
    required native_storage.Fit fit,
    required Map<int, int> skills,
    required Map<int, native_storage.DynamicItem> dynamicItems,
  }) => throw UnimplementedError();

  @override
  RustArcIncrementStrongCountFnType get rust_arc_increment_strong_count_FitEngine =>
      throw UnimplementedError();

  @override
  RustArcDecrementStrongCountFnType get rust_arc_decrement_strong_count_FitEngine =>
      throw UnimplementedError();

  @override
  CrossPlatformFinalizerArg get rust_arc_decrement_strong_count_FitEnginePtr =>
      throw UnimplementedError();

  @override
  RustArcIncrementStrongCountFnType get rust_arc_increment_strong_count_FitEngineData =>
      throw UnimplementedError();

  @override
  RustArcDecrementStrongCountFnType get rust_arc_decrement_strong_count_FitEngineData =>
      throw UnimplementedError();

  @override
  CrossPlatformFinalizerArg get rust_arc_decrement_strong_count_FitEngineDataPtr =>
      throw UnimplementedError();

  @override
  RustArcIncrementStrongCountFnType get rust_arc_increment_strong_count_FitStorage =>
      throw UnimplementedError();

  @override
  RustArcDecrementStrongCountFnType get rust_arc_decrement_strong_count_FitStorage =>
      throw UnimplementedError();

  @override
  CrossPlatformFinalizerArg get rust_arc_decrement_strong_count_FitStoragePtr =>
      throw UnimplementedError();
}

// ── Helpers ─────────────────────────────────────────────────────────────────────

ResourceIndex _testResourceIndex() {
  final ri = ResourceIndex()..schemaVersion = 1;
  for (final id in const [
    "resource://static/native/types.pb2",
    "resource://static/native/dogmaAttributes.pb2",
    "resource://static/native/dogmaEffects.pb2",
    "resource://static/native/typeDogma.pb2",
    "resource://static/native/dbuffcollections.pb2",
  ]) {
    ri.entries.add(
      ResourceIndex_Entry()
        ..resourceId = id
        ..contentHash = "0" * 64
        ..size = Int64(0),
    );
  }
  return ri;
}

/// Builds a [ResourceBlobProxy] over an in-memory asset store for [ri].
///
/// The engine resolves the five `.pb2` entries via [ResourceBlobProxy.resolvePath]
/// (native path math only — no disk reads), and the FRB layer is stubbed, so no
/// real blobs need to exist.
ResourceBlobProxy _proxy(ResourceIndex ri) => ResourceBlobProxy(AssetStore(), ri);

late String _tempDir;
late _StubRustLibApi _stubApi;

ProviderContainer _container({required ResourceBlobProxy? proxy}) =>
    ProviderContainer(overrides: [resourceBlobProxyProvider.overrideWith((ref) async => proxy)]);

void main() {
  setUpAll(() {
    _stubApi = _StubRustLibApi();
    RustLib.initMock(api: _stubApi);
    NativeEngineAvailability.setAvailable(value: true);
    final logDir = Directory.systemTemp.createTempSync("efa_engine_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

  setUp(() {
    _stubApi.engineInitError = null;
    _tempDir = Directory.systemTemp.createTempSync("efa_engine_test_").path;
    PathProvider.documentsPath = _tempDir;
    PathProvider.appSupportPath = _tempDir;
  });

  tearDown(() {
    final dir = Directory(_tempDir);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group("NativeFitEngineService", () {
    test("starts in notInitialized state", () async {
      final container = _container(proxy: null);
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, "not initialized");
    });

    test("initializes via retry when a proxy is available", () async {
      final container = _container(proxy: _proxy(_testResourceIndex()));
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, "initialized");
    });

    test("retry re-initializes successfully on second call", () async {
      final container = _container(proxy: _proxy(_testResourceIndex()));
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, "initialized");
    });

    test("transitions to error when resource index is missing engine entries", () async {
      final container = _container(proxy: _proxy(ResourceIndex()..schemaVersion = 1));
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, contains("error"));
    });

    test("degrades gracefully when the native engine is unavailable", () async {
      NativeEngineAvailability.setAvailable(value: false);
      addTearDown(() => NativeEngineAvailability.setAvailable(value: true));
      final container = _container(proxy: _proxy(_testResourceIndex()));
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, contains("error"));
      expect(state.errorMessageKey, FitErrorMessageKey.fitCalculationsUnavailable);
    });

    test("surfaces a registered NativeError as ErrorInfo on init failure", () async {
      _stubApi.engineInitError = const native_error.NativeError(
        id: ErrorIds.nativeEngineInitializationFailed,
        tag: "native.engine.initialization-failed",
        attributesJson: '{"source":"files"}',
      );
      final container = _container(proxy: _proxy(_testResourceIndex()));
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, contains("error"));
      expect(state.errorMessageKey, FitErrorMessageKey.fitCalculationsUnavailable);
      final info = state.errorInfo;
      expect(info, isNotNull);
      expect(info!.id, ErrorIds.nativeEngineInitializationFailed);
      expect(info.tag, "native.engine.initialization-failed");
      expect(info.attributes, {"source": "files"});
    });

    test("keeps errorInfo null for unregistered init failures", () async {
      _stubApi.engineInitError = Exception("blob store exploded");
      final container = _container(proxy: _proxy(_testResourceIndex()));
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, contains("error"));
      expect(state.errorMessageKey, FitErrorMessageKey.fitCalculationsUnavailable);
      expect(state.errorInfo, isNull);
    });

    test("retry is no-op when no proxy is available", () async {
      final container = _container(proxy: null);
      addTearDown(container.dispose);

      await container.read(resourceBlobProxyProvider.future);
      await container.read(nativeFitEngineServiceProvider.notifier).retry();

      final state = container.read(nativeFitEngineServiceProvider);
      expect(state.debugOnlyDisplayState, "not initialized");
    });
  });
}
