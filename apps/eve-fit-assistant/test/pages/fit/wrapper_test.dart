@TestOn("vm")
library;

import "dart:io";
import "dart:typed_data";

import "package:efa_constant/eve.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/fit.pb.dart" as proto_fit;
import "package:efa_proto/types.pb.dart" as pb_types;
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/native/api/output.dart" as native;
import "package:eve_fit_assistant/native/api/storage.dart" as native_storage;
import "package:eve_fit_assistant/pages/fit/page.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";

const String _fitId = "fit-wrapper-test-fit";
const int _shipTypeId = 37604;
const int _moduleTypeId = 41491;
const int _otherModuleTypeId = 41492;
const int _moduleGroupId = 76;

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
  _FakeFitRegistryManager(this._initial);

  final FitRegistry _initial;

  @override
  FitRegistry build() => _initial;

  @override
  void updateFit(FitMetadata metadata) {
    state = state.copyWith(fits: state.fits.add(metadata.fitId, metadata));
  }
}

proto_fit.Ship _ship({int mediumSlots = 0, int highSlots = 0, int turretSlots = 0}) =>
    proto_fit.Ship(
      typeId: _shipTypeId,
      mediumSlots: mediumSlots,
      highSlots: highSlots,
      turretSlots: turretSlots,
    );

FitStorage _fitStorage({required proto_fit.Ship ship, int fitted = 1, bool high = false}) {
  final fit = FitStorage.empty(
    const FitMetadata(
      fitId: _fitId,
      shipTypeId: _shipTypeId,
      name: "Test Fit",
      lastModified: 0,
      description: "",
      checkoutRef: CheckoutRef(checkoutId: "", serverId: ""),
    ),
    ship,
  );
  const module = FitModuleItem(
    itemId: FitStorageItemId.item(id: _moduleTypeId),
    state: FitItemState.passive,
    charge: Option.none(),
  );
  final rackSize = high ? ship.highSlots : ship.mediumSlots;
  final modules = IList(
    List<Option<FitModuleItem>>.generate(
      rackSize,
      (index) => index < fitted ? const Option.of(module) : const Option.none(),
    ),
  );
  final slots = fit.body.slots;
  return fit.copyWith(
    body: fit.body.copyWith(
      slots: high ? slots.copyWith(high: modules) : slots.copyWith(medium: modules),
    ),
  );
}

pb_types.Type _moduleType({double? staticLimit}) {
  final type = pb_types.Type(typeId: _moduleTypeId, groupId: _moduleGroupId);
  if (staticLimit != null) {
    type.dogmaAttributes.add(
      pb_types.Type_DogmaAttributeValue(
        dogmaAttributeId: EveConstAttrID.maxGroupFitted,
        value: staticLimit,
      ),
    );
  }
  return type;
}

RepoCollectionService _collection({
  required proto_fit.Ship ship,
  double? staticLimit,
  bool highSlot = false,
}) {
  final collection = Collection()
    ..ships[_shipTypeId] = ship
    ..types[_moduleTypeId] = _moduleType(staticLimit: staticLimit)
    ..slots = proto_fit.Slots();
  if (highSlot) {
    collection.slots.highSlots[_moduleTypeId] = proto_fit.Slots_HighSlot(
      typeId: _moduleTypeId,
      isTurret: true,
    );
  }
  return RepoCollectionService.forTest(collection: collection);
}

native.Item _nativeItem({
  required native_storage.ItemID itemId,
  required native.OutSlot slot,
  Map<int, native.Attribute> attributes = const {},
}) => native.Item(
  itemId: itemId,
  slot: slot,
  state: native.EffectCategory.passive,
  attributes: attributes,
  effects: Int32List(0),
);

native.Ship _emulatedSource({
  required double limit,
  bool high = false,
  int nativeTypeId = _moduleTypeId,
  int hullTypeId = _shipTypeId,
}) {
  final hull = _nativeItem(
    itemId: native_storage.ItemID.item(hullTypeId),
    slot: const native.OutSlot(slotType: native.OutSlotType.fake()),
  );
  final fakeItem = _nativeItem(
    itemId: const native_storage.ItemID.item(0),
    slot: const native.OutSlot(slotType: native.OutSlotType.fake()),
  );
  final source = _nativeItem(
    itemId: native_storage.ItemID.item(nativeTypeId),
    slot: native.OutSlot(
      slotType: high ? const native.OutSlotType.high() : const native.OutSlotType.medium(),
      index: 0,
    ),
    attributes: {
      EveConstAttrID.maxGroupFitted: native.Attribute(
        baseValue: 0,
        value: limit,
        buffs: Int32List(0),
        trackedModifiers: const [],
      ),
    },
  );
  return native.Ship(
    hull: hull,
    modules: [source],
    skills: const [],
    implants: const [],
    boosters: const [],
    character: fakeItem,
    damageProfile: const native_storage.DamageProfile(
      em: 0.25,
      explosive: 0.25,
      kinetic: 0.25,
      thermal: 0.25,
    ),
    structure: fakeItem,
    target: fakeItem,
    validationIssues: const [],
  );
}

int _occupiedSlots(FitStorage fit, {bool high = false}) {
  final slots = high ? fit.body.slots.high : fit.body.slots.medium;
  return slots.where((slot) => slot.isSome()).length;
}

void main() {
  setUpAll(() {
    GlobalLogger.init(
      Directory.systemTemp.createTempSync("efa-fit-wrapper-test").path,
      enableDebugLog: false,
    );
  });

  Future<FitStorage> fillSlots(
    WidgetTester tester, {
    required FitStorage fit,
    required RepoCollectionService collection,
    native.Ship? emulated,
    bool high = false,
  }) async {
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeCheckoutProvider.overrideWithValue(const None()),
          activeCheckoutIdProvider.overrideWithValue(const None()),
          repoCollectionProvider.overrideWithValue(collection),
          fitsDocStoreProvider.overrideWithValue(_InMemoryDocStore()),
          fitRegistryManagerProvider.overrideWith(
            () => _FakeFitRegistryManager(FitRegistry(fits: IMap({_fitId: fit.metadata}))),
          ),
          fitProvider(_fitId).overrideWithBuild(
            (ref, notifier) => FitServiceState.loaded(
              status: FitServiceStatus.loaded(lastSync: DateTime.fromMillisecondsSinceEpoch(0)),
              fit: fit,
            ),
          ),
          fitEmulatorServiceProvider(_fitId).overrideWithBuild(
            (ref, notifier) => emulated == null
                ? const FitEmulatorState.notInitialized()
                : FitEmulatorState.emulated(output: emulated),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            ref
              ..watch(fitProvider(_fitId))
              ..watch(fitEmulatorServiceProvider(_fitId));
            widgetRef = ref;
            return const SizedBox();
          },
        ),
      ),
    );

    final wrapper = FitWrapper(
      wrapped: widgetRef.read(fitProvider(_fitId).notifier),
      fitId: _fitId,
      ref: widgetRef,
    );
    await wrapper.fillSlotsFromSlot(
      high ? const SlotIdentifier.high(index: 0) : const SlotIdentifier.medium(index: 0),
    );
    return widgetRef.read(fitProvider(_fitId)).fit;
  }

  testWidgets("fill stops at the dynamically calculated group fitting limit", (tester) async {
    final ship = _ship(mediumSlots: 4);
    final result = await fillSlots(
      tester,
      fit: _fitStorage(ship: ship),
      collection: _collection(ship: ship),
      emulated: _emulatedSource(limit: 1),
    );

    expect(_occupiedSlots(result), 1);
  });

  testWidgets("fill uses the full remaining dynamic group allowance", (tester) async {
    final ship = _ship(mediumSlots: 4);
    final result = await fillSlots(
      tester,
      fit: _fitStorage(ship: ship),
      collection: _collection(ship: ship),
      emulated: _emulatedSource(limit: 3),
    );

    expect(_occupiedSlots(result), 3);
  });

  testWidgets("fill falls back to the static group fitting limit", (tester) async {
    final ship = _ship(mediumSlots: 4);
    final result = await fillSlots(
      tester,
      fit: _fitStorage(ship: ship),
      collection: _collection(ship: ship, staticLimit: 2),
    );

    expect(_occupiedSlots(result), 2);
  });

  testWidgets("fill ignores an emulated module that does not match the source", (tester) async {
    final ship = _ship(mediumSlots: 4);
    final result = await fillSlots(
      tester,
      fit: _fitStorage(ship: ship),
      collection: _collection(ship: ship, staticLimit: 2),
      emulated: _emulatedSource(limit: 1, nativeTypeId: _otherModuleTypeId),
    );

    expect(_occupiedSlots(result), 2);
  });

  testWidgets("fill ignores emulated output from a different hull", (tester) async {
    final ship = _ship(mediumSlots: 4);
    final result = await fillSlots(
      tester,
      fit: _fitStorage(ship: ship),
      collection: _collection(ship: ship, staticLimit: 2),
      emulated: _emulatedSource(limit: 1, hullTypeId: 587),
    );

    expect(_occupiedSlots(result), 2);
  });

  testWidgets("fill applies hardpoint and dynamic group limits together", (tester) async {
    final ship = _ship(highSlots: 4, turretSlots: 2);
    final result = await fillSlots(
      tester,
      fit: _fitStorage(ship: ship, high: true),
      collection: _collection(ship: ship, highSlot: true),
      emulated: _emulatedSource(limit: 3, high: true),
      high: true,
    );

    expect(_occupiedSlots(result, high: true), 2);
  });
}
