@TestOn("vm")
library;

import "dart:convert";
import "dart:io";
import "dart:typed_data";
import "dart:ui" as ui;

import "package:eve_fit_assistant/config/locale.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:efa_constant/eve.dart";
import "package:efa_fit/efa_fit.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/announcements/repository/announcement_repository.dart";
import "package:eve_fit_assistant/features/fit_io/snapshot_export.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/fit.pb.dart" as proto_fit;
import "package:efa_proto/types.pb.dart" as pb_types;
import "package:efa_proto/utils.pb.dart" as pb_utils;
import "package:eve_fit_assistant/native/api/output.dart" as native;
import "package:eve_fit_assistant/native/api/storage.dart" as native_storage;
import "package:eve_fit_assistant/native/api/validation.dart" as native_validation;
import "package:eve_fit_assistant/pages/fit/components/system_effect/system_effect_catalog.dart";
import "package:eve_fit_assistant/pages/fit/page.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "../../test_helpers.dart";

const String _fitId = "screenshot-test-fit";
const int _shipTypeId = 587;

proto_fit.Ship _shipProto() => proto_fit.Ship()..typeId = _shipTypeId;

native.Item _item([Map<int, double> attributes = const {}]) => native.Item(
  itemId: const native_storage.ItemID.item(0),
  slot: const native.OutSlot(slotType: native.OutSlotType.high(), index: 0),
  state: native.EffectCategory.active,
  attributes: {
    for (final entry in attributes.entries)
      entry.key: native.Attribute(
        baseValue: entry.value,
        value: entry.value,
        buffs: Int32List(0),
        trackedModifiers: const [],
      ),
  },
  effects: Int32List(0),
);

native.Ship _emulatedShip({
  required bool overCapacity,
  Map<int, double> hullAttributes = const {},
}) => native.Ship(
  hull: _item({
    EveConstAttrID.cpuOutput: 100,
    EveConstExtendedAttrID.cpuFree: overCapacity ? -20 : 20,
    EveConstAttrID.powerOutput: 50,
    EveConstExtendedAttrID.powerFree: 5,
    ...hullAttributes,
  }),
  modules: const [],
  skills: const [],
  implants: const [],
  boosters: const [],
  character: _item(),
  damageProfile: const native_storage.DamageProfile(
    em: 0.25,
    explosive: 0.25,
    kinetic: 0.25,
    thermal: 0.25,
  ),
  structure: _item(),
  target: _item(),
  validationIssues: [
    if (overCapacity)
      const native_validation.ValidationIssue(
        slotType: native_validation.ValidationSlotType.ship,
        kind: native_validation.ValidationIssueKind.error(
          native_validation.ValidationErrorKey.cpuExceeded(expected: 100, actual: 120),
        ),
      ),
  ],
);

FitStorage _fitStorage({
  List<FitSystemBuff> systemBuffs = const [],
  double securityStatus = 0.0,
}) {
  final fit = FitStorage.empty(
    const FitMetadata(
      fitId: _fitId,
      shipTypeId: _shipTypeId,
      name: "Over Capacity",
      lastModified: 0,
      description: "",
      checkoutRef: CheckoutRef(checkoutId: "test-checkout", serverId: "test-server"),
    ),
    _shipProto(),
  );
  return fit.copyWith(
    body: fit.body.copyWith(
      systemBuffs: systemBuffs.toIList(),
      securityStatus: securityStatus,
    ),
  );
}

RepoCollectionService _collection() {
  final collection = Collection();
  collection.ships[_shipTypeId] = _shipProto();
  collection.types[_shipTypeId] = pb_types.Type(
    typeId: _shipTypeId,
    typeName: pb_utils.LocalizationID(id: 1),
  );
  return RepoCollectionService.forTest(collection: collection);
}

Future<void> _pumpScreenshotPage(
  WidgetTester tester, {
  required bool overCapacity,
  Map<int, double> hullAttributes = const {},
  List<FitSystemBuff> systemBuffs = const [],
  double securityStatus = 0.0,
  Locale locale = Locale.en,
  void Function(WidgetRef ref)? onRef,
}) async {
  final fit = _fitStorage(systemBuffs: systemBuffs, securityStatus: securityStatus);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appVersionProvider.overrideWith((_) async => "1.0.0"),
        appSettingServiceProvider.overrideWithValue(
          AppSetting(
            locale: locale,
            enableDebugLog: false,
            shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
            showCheckoutImpactWarnings: true,
            typeListReturnBehavior: TypeListReturnBehavior.previousPage,
            developerMode: false,
            remoteContent: RemoteContentSetting(originUrl: "https://example.com"),
          ),
        ),
        repoCollectionProvider.overrideWithValue(_collection()),
        localizationDbServiceProvider.overrideWith((ref) async => null),
        imageAssetServiceProvider.overrideWith((ref) => null),
        fitProvider(_fitId).overrideWithBuild(
          (ref, notifier) => FitServiceState.loaded(
            status: FitServiceStatus.loaded(lastSync: DateTime.fromMillisecondsSinceEpoch(0)),
            fit: fit,
          ),
        ),
        fitEmulatorServiceProvider(_fitId).overrideWithBuild(
          (ref, notifier) => FitEmulatorState.emulated(
            output: _emulatedShip(overCapacity: overCapacity, hullAttributes: hullAttributes),
          ),
        ),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          onRef?.call(ref);
          return testApp(
            // The flutter_test font metrics are much wider than real fonts; scale
            // text down so fixed-width screenshot columns do not overflow.
            const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(0.5)),
              child: FitScreenshotPage(fitId: _fitId),
            ),
          );
        },
      ),
    ),
  );
  await tester.pump();
}

Finder _errorIssueTrigger() => find.byWidgetPredicate(
  (widget) => widget is WarningTrigger && widget.type == WarningType.error,
);

void main() {
  setUpAll(() {
    final logDir = Directory.systemTemp.createTempSync("efa_screenshot_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

  testWidgets("over-capacity fit surfaces ship issues in the screenshot output", (tester) async {
    await _pumpScreenshotPage(tester, overCapacity: true);

    expect(find.byType(FitScreenshotPage), findsOneWidget);
    expect(_errorIssueTrigger(), findsOneWidget);

    await tester.ensureVisible(_errorIssueTrigger());
    await tester.pumpAndSettle();
    await tester.tap(_errorIssueTrigger());
    await tester.pumpAndSettle();

    final l10n = lookupAppLocalizations(const ui.Locale("zh"));
    expect(find.text(l10n.fitIssueCpuExceeded), findsOneWidget);
  });

  testWidgets("clean fit renders no issue trigger in the screenshot output", (tester) async {
    await _pumpScreenshotPage(tester, overCapacity: false);

    expect(find.byType(FitScreenshotPage), findsOneWidget);
    expect(find.byType(WarningTrigger), findsNothing);

    final l10n = lookupAppLocalizations(const ui.Locale("zh"));
    expect(find.text(l10n.fitAttributeTabEnergyWarfareNeutralizer(rate: "0.0")), findsNothing);
    expect(find.text(l10n.fitAttributeTabEnergyWarfareNosferatu(rate: "0.0")), findsNothing);
    expect(find.text(l10n.fitEnvironmentPresets), findsNothing);
    expect(find.text(l10n.fitEnvironmentSecurityStatus), findsNothing);
  });

  testWidgets("screenshot output includes detailed environment effects", (tester) async {
    const presetId = "wormhole.pulsar.6";
    await _pumpScreenshotPage(
      tester,
      overCapacity: false,
      systemBuffs: const [
        FitSystemBuff(buffId: -2001, value: 1.75, presetId: presetId),
        FitSystemBuff(buffId: -2003, value: 50.0, presetId: presetId),
        FitSystemBuff(buffId: -2006, value: -12.5),
      ],
      securityStatus: 3.5,
    );

    final l10n = lookupAppLocalizations(const ui.Locale("zh"));
    final preset = systemEffectPresetById[presetId]!;
    expect(find.text(l10n.fitEnvironmentPresets), findsOneWidget);
    expect(find.text(preset.en), findsOneWidget);
    expect(find.text(systemBuffLibraryById[-2001]!.en), findsOneWidget);
    expect(find.text(systemBuffLibraryById[-2003]!.en), findsOneWidget);
    expect(find.text("1.75"), findsOneWidget);
    expect(find.text(l10n.fitEnvironmentCustomBuffs), findsOneWidget);
    expect(find.text(systemBuffLibraryById[-2006]!.en), findsOneWidget);
    expect(find.text("${l10n.fitEnvironmentBuffValue} -12.5"), findsOneWidget);
    expect(find.text(l10n.fitEnvironmentSecurityStatus), findsOneWidget);
    expect(find.text("3.5"), findsOneWidget);
  });

  testWidgets("screenshot output localizes environment effects", (tester) async {
    const presetId = "wormhole.pulsar.6";
    await _pumpScreenshotPage(
      tester,
      overCapacity: false,
      systemBuffs: const [FitSystemBuff(buffId: -2001, value: 1.75, presetId: presetId)],
      locale: Locale.zh,
    );

    expect(find.text(systemEffectPresetById[presetId]!.zh), findsOneWidget);
    expect(find.text(systemBuffLibraryById[-2001]!.zh), findsOneWidget);
  });

  testWidgets("screenshot output labels unknown environment effects", (tester) async {
    const presetId = "unknown.test";
    const buffId = 999999;
    await _pumpScreenshotPage(
      tester,
      overCapacity: false,
      systemBuffs: const [FitSystemBuff(buffId: buffId, value: 1.0, presetId: presetId)],
    );

    final l10n = lookupAppLocalizations(const ui.Locale("zh"));
    expect(find.text(l10n.fitEnvironmentUnknownPreset(presetId: presetId)), findsOneWidget);
    expect(find.text(l10n.fitEnvironmentUnknownBuff(buffId: buffId)), findsOneWidget);
  });

  testWidgets("screenshot output includes separate energy warfare rates", (tester) async {
    await _pumpScreenshotPage(
      tester,
      overCapacity: false,
      hullAttributes: {
        EveConstExtendedAttrID.energyNeutralizerRate: 120.5,
        EveConstExtendedAttrID.energyNosferatuRate: 40.25,
      },
    );

    final l10n = lookupAppLocalizations(const ui.Locale("zh"));
    expect(find.byType(EnergyWarfare), findsOneWidget);
    expect(find.text(l10n.fitAttributeTabEnergyWarfareNeutralizer(rate: "120.5")), findsOneWidget);
    expect(find.text(l10n.fitAttributeTabEnergyWarfareNosferatu(rate: "40.3")), findsOneWidget);
  });

  testWidgets("snapshot export preserves the engine energy warfare rates", (tester) async {
    late WidgetRef ref;
    await _pumpScreenshotPage(
      tester,
      overCapacity: false,
      hullAttributes: {
        EveConstExtendedAttrID.energyNeutralizerRate: 120.5,
        EveConstExtendedAttrID.energyNosferatuRate: 40.25,
      },
      onRef: (value) => ref = value,
    );

    final encoded = await FitSnapshotExporter(ref).export(fitId: _fitId, fit: _fitStorage());
    final snapshot = decodeFitSnapshot(base64Decode(encoded));

    expect(snapshot.statistics.hasEnergyWarfare(), isTrue);
    expect(snapshot.statistics.energyWarfare.neutralizerGjPerS, 120.5);
    expect(snapshot.statistics.energyWarfare.nosferatuGjPerS, 40.25);
  });
}
