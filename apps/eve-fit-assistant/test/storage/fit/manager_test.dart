@TestOn("vm")
library;

import "dart:convert";
import "dart:io";

import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/fit.pb.dart" as proto_fit;
import "package:eve_fit_assistant/config/locale.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/persistence.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_registry.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";
import "package:riverpod/riverpod.dart";

Option<CheckoutRegistryEntry> _active(String checkoutId, String serverId) => Some(
  CheckoutRegistryEntry(
    channel: "test-channel",
    serverId: serverId,
    resourceSnapshotHash: "test-snapshot-hash",
    createdAt: "2024-01-01T00:00:00Z",
  ),
);

class _InMemoryDocStore implements DocStore {
  final Map<String, String> docs = {};

  @override
  Future<void> init() async {}

  @override
  Future<String?> read(String key) async => docs[key];

  @override
  Future<bool> exists(String key) async => docs.containsKey(key);

  @override
  Future<void> write(String key, String value) async {
    docs[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    docs.remove(key);
  }

  @override
  Future<List<String>> keys() async => docs.keys.toList();
}

class _FakeFitRegistryManager extends FitRegistryManager {
  @override
  FitRegistry build() => const FitRegistry(fits: IMap.empty());

  @override
  void updateFit(FitMetadata metadata) {
    state = state.copyWith(fits: state.fits.add(metadata.fitId, metadata));
  }
}

proto_fit.Ship _testShip() => proto_fit.Ship()
  ..typeId = 1234
  ..highSlots = 8
  ..mediumSlots = 5
  ..lowSlots = 6
  ..rigSlots = 3
  ..subsystemSlots = 1
  ..serviceSlots = 0
  ..turretSlots = 8
  ..launcherSlots = 2
  ..fighterTubes = 2;

RepoCollectionService _collectionWithShip(proto_fit.Ship ship) {
  final collection = Collection();
  collection.ships[ship.typeId] = ship;
  return RepoCollectionService.forTest(collection: collection);
}

late String _tempDir;

ProviderContainer _container({
  required Option<CheckoutRegistryEntry> active,
  required String activeCheckoutId,
  required proto_fit.Ship ship,
  DocStore? store,
}) {
  final collection = _collectionWithShip(ship);

  return ProviderContainer(
    overrides: [
      if (store != null) ...[
        fitsDocStoreProvider.overrideWithValue(store),
        fitRegistryManagerProvider.overrideWith(_FakeFitRegistryManager.new),
      ],
      activeCheckoutProvider.overrideWithValue(active),
      activeCheckoutIdProvider.overrideWithValue(
        activeCheckoutId.isEmpty ? const None() : Some(activeCheckoutId),
      ),
      repoCollectionProvider.overrideWithValue(collection),
      appSettingServiceProvider.overrideWithValue(
        const AppSetting(
          locale: Locale.en,
          enableDebugLog: false,
          shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
          showCheckoutImpactWarnings: true,
          typeListReturnBehavior: TypeListReturnBehavior.previousPage,
          developerMode: false,
          remoteContent: RemoteContentSetting(originUrl: "https://example.com"),
        ),
      ),
    ],
  );
}

void main() {
  setUpAll(() {
    final logDir = Directory.systemTemp.createTempSync("efa_mgr_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

  setUp(() {
    _tempDir = Directory.systemTemp.createTempSync("efa_mgr_test_").path;
    PathProvider.documentsPath = _tempDir;
    PathProvider.appSupportPath = _tempDir;
  });

  tearDown(() {
    final dir = Directory(_tempDir);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group("newFit", () {
    test("throws StateError when no active checkout", () {
      final container = _container(active: const None(), activeCheckoutId: "", ship: _testShip());
      addTearDown(container.dispose);

      expect(
        () => container.read(fitManagerProvider.notifier).newFit(1234, "Test"),
        throwsA(isA<StateError>()),
      );
    });

    test("stamps CheckoutRef from active checkout", () async {
      final ship = _testShip();
      final container = _container(
        active: _active("checkout-abc", "Serenity"),
        activeCheckoutId: "checkout-abc",
        ship: ship,
      );
      addTearDown(container.dispose);

      final (metadata, _) = await container
          .read(fitManagerProvider.notifier)
          .newFit(1234, "Test Fit");

      expect(metadata.checkoutRef.checkoutId, "checkout-abc");
      expect(metadata.checkoutRef.serverId, "Serenity");
      expect(metadata.shipTypeId, 1234);
      expect(metadata.name, "Test Fit");
    });
  });

  group("duplicateFit", () {
    test("creates an independent fit and preserves its checkout reference", () async {
      final ship = _testShip();
      final store = _InMemoryDocStore();
      final container = _container(
        active: const None(),
        activeCheckoutId: "",
        ship: ship,
        store: store,
      );
      addTearDown(container.dispose);

      final base = FitStorage.empty(
        const FitMetadata(
          fitId: "duplicate-source",
          shipTypeId: 1234,
          name: "Source Fit",
          lastModified: 0,
          description: "Source description",
          checkoutRef: CheckoutRef(checkoutId: "old-checkout", serverId: "Serenity"),
        ),
        ship,
      );
      final source = base.copyWith(
        body: base.body.copyWith(
          securityStatus: -5,
          drones: IList(const [
            FitDroneItem(
              itemId: FitStorageItemId.dynamic(dynamicId: 7),
              state: FitItemState.active,
              quantity: 2,
            ),
          ]),
        ),
        dynamicRegistry: FitDynamicRegistry(
          dynamicItems: IMap({
            7: FitDynamicItem(
              dynamicItemId: 7,
              originTypeId: 2203,
              typeId: 60478,
              modifierTypeId: 60460,
              dynamicAttributes: IMap(const {64: 1.05}),
            ),
          }),
        ),
      );
      final sourceText = jsonEncode(encodeFitStorage(source));
      store.docs["duplicate-source.json"] = sourceText;

      final duplicated = await container
          .read(fitManagerProvider.notifier)
          .duplicateFit("duplicate-source", name: "Source Fit Copy");

      expect(duplicated.fitId, isNot(source.metadata.fitId));
      expect(duplicated.name, "Source Fit Copy");
      expect(duplicated.description, source.metadata.description);
      expect(duplicated.checkoutRef, source.metadata.checkoutRef);
      expect(duplicated.lastModified, greaterThan(source.metadata.lastModified));
      expect(container.read(fitRegistryManagerProvider).fits[duplicated.fitId], duplicated);

      final duplicatedText = store.docs["${duplicated.fitId}.json"];
      expect(duplicatedText, isNotNull);
      final saved = decodeFitStorage(
        jsonDecode(duplicatedText!) as Map<String, dynamic>,
      ).fit;
      expect(saved.metadata, duplicated);
      expect(saved.body, source.body);
      expect(saved.dynamicRegistry, source.dynamicRegistry);
      expect(store.docs["duplicate-source.json"], sourceText);
    });

    test("throws StateError when the source fit file is missing", () async {
      final store = _InMemoryDocStore();
      final container = _container(
        active: const None(),
        activeCheckoutId: "",
        ship: _testShip(),
        store: store,
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(fitManagerProvider.notifier).duplicateFit("missing", name: "Missing Copy"),
        throwsA(isA<StateError>()),
      );
      expect(container.read(fitRegistryManagerProvider).fits, isEmpty);
    });
  });

  group("importFit", () {
    test("throws StateError when no active checkout", () {
      final container = _container(active: const None(), activeCheckoutId: "", ship: _testShip());
      addTearDown(container.dispose);

      final imported = FitStorage.empty(
        const FitMetadata(
          fitId: "import-src",
          shipTypeId: 1234,
          name: "Source Fit",
          lastModified: 0,
          description: "",
          checkoutRef: CheckoutRef(checkoutId: "old-checkout", serverId: "Serenity"),
        ),
        _testShip(),
      );
      expect(
        () => container.read(fitManagerProvider.notifier).importFit(imported),
        throwsA(isA<StateError>()),
      );
    });

    test("stamps CheckoutRef from active checkout", () async {
      final ship = _testShip();
      final container = _container(
        active: _active("checkout-xyz", "Serenity"),
        activeCheckoutId: "checkout-xyz",
        ship: ship,
      );
      addTearDown(container.dispose);

      final imported = FitStorage.empty(
        const FitMetadata(
          fitId: "import-src",
          shipTypeId: 1234,
          name: "Imported",
          lastModified: 0,
          description: "",
          checkoutRef: CheckoutRef(checkoutId: "old-checkout", serverId: "Serenity"),
        ),
        ship,
      );
      final metadata = await container.read(fitManagerProvider.notifier).importFit(imported);

      expect(metadata.checkoutRef.checkoutId, "checkout-xyz");
      expect(metadata.checkoutRef.serverId, "Serenity");
    });
  });
}
