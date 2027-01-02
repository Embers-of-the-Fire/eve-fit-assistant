@TestOn("vm")
library;

import "dart:io";
import "dart:typed_data";

import "package:efa_proto/categories.pb.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/dogma_attributes.pb.dart";
import "package:efa_proto/fit.pb.dart" as fit;
import "package:efa_proto/groups.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/meta_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:efa_proto/utils.pb.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
import "package:eve_fit_assistant/components/inspector.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/market_price/models/fit_price.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/native/api/output.dart" as native;
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/pages/view.dart";
import "package:eve_fit_assistant/presentations/legacy/item_detail/page.dart";
import "package:eve_fit_assistant/presentations/legacy/type_database/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/item_detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/page.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/model_asset.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart" show modelAssetServiceProvider;
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

final _names = {
  600: "Ship",
  601: "Module",
  610: "Frigate",
  611: "Afterburner",
  612: "Armor",
  620: "Tech I",
  621: "Tech II",
  622: "Faction",
  700: "Rifter",
  701: "Zulu Afterburner",
  702: "Alpha Afterburner",
  703: "Federal Afterburner",
  704: "Armor Plate",
  705: "A fast frigate.",
  706: "Minmatar",
  for (var i = 0; i < 80; i++) 800 + i: "Long localized module $i",
};

class _FakeLocalizationDbService extends Fake implements LocalizationDbService {
  @override
  Future<String> localizedName(int id, String locale) async => _names[id] ?? "";

  @override
  String? localizedNameCached(int id, String locale) => _names[id];

  @override
  Future<Map<int, String>> localizedNames(Iterable<int> ids, String locale) async => {
    for (final id in ids) id: ?_names[id],
  };

  @override
  Future<Map<int, String>> searchNames(String query, String locale, {int? limit = 20}) async {
    final tokens = query.trim().toLowerCase().split(RegExp(r"\s+"));
    final hits = _names.entries
        .where((entry) => tokens.every((token) => entry.value.toLowerCase().contains(token)))
        .toList();
    return {for (final entry in limit == null ? hits : hits.take(limit)) entry.key: entry.value};
  }

  @override
  Future<void> close() async {}
}

class _TestAppSettingService extends AppSettingService {
  _TestAppSettingService(this._initial);

  final AppSetting _initial;

  @override
  AppSetting build() => _initial;

  @override
  void update(AppSetting Function(AppSetting) updater) => state = updater(state);
}

class _AvailableModelAssetService extends Fake implements ModelAssetService {
  @override
  bool hasShipModel(int typeId, ShipModelVariant variant) => true;
}

class _EmulatedShip extends Fake implements native.Ship {
  @override
  final native.Item hull = _Hull();
}

class _Hull extends Fake implements native.Item {
  @override
  final attributes = {
    37: native.Attribute(
      baseValue: 365,
      value: 404.639,
      buffs: Int32List(0),
      trackedModifiers: [
        for (var i = 1; i <= 20; i++)
          native.ModifierTracker(
            source: const native.ModifierSource.effect(
              native.Effect(
                operator_: native.EffectOperator.postPercent,
                penalty: true,
                source: native.FitObject.ship(),
                sourceCategory: native.EffectCategory.passive,
                sourceAttributeId: 37,
              ),
            ),
            originalValue: i + 0.5,
            normalizedValue: (i + 0.5) / 100,
            penalizedValue: i / 100,
          ),
      ],
    ),
  };
}

void main() {
  late Directory temp;
  late RepoCollectionService collection;
  late Collection data;
  late bool collectionAvailable;
  late LocalizationDbService localization;

  setUp(() async {
    collectionAvailable = true;
    temp = Directory.systemTemp.createTempSync("efa_type_database_");
    PathProvider.appSupportPath = temp.path;
    await AppSettingService.init();
    data = Collection()
      ..categories[6] = Category(categoryId: 6, categoryName: LocalizationID(id: 600))
      ..categories[7] = Category(categoryId: 7, categoryName: LocalizationID(id: 601))
      ..groups[25] = Group(groupId: 25, categoryId: 6, groupName: LocalizationID(id: 610))
      ..groups[46] = Group(groupId: 46, categoryId: 7, groupName: LocalizationID(id: 611))
      ..groups[47] = Group(groupId: 47, categoryId: 7, groupName: LocalizationID(id: 612))
      ..metaGroups[1] = MetaGroup(metaGroupId: 1, metaGroupName: LocalizationID(id: 620))
      ..metaGroups[2] = MetaGroup(metaGroupId: 2, metaGroupName: LocalizationID(id: 621))
      ..metaGroups[4] = MetaGroup(metaGroupId: 4, metaGroupName: LocalizationID(id: 622))
      ..dogmaAttributes[37] = DogmaAttribute(
        dogmaAttributeId: 37,
        name: "Maximum velocity",
        description: "Maximum ship speed.",
        published: true,
        highIsGood: true,
      )
      ..marketGroups[6] = MarketGroup(marketGroupId: 6, marketGroupName: LocalizationID(id: 706))
      ..types[587] = pb.Type(
        typeId: 587,
        marketGroupId: 6,
        dogmaAttributes: [pb.Type_DogmaAttributeValue(dogmaAttributeId: 37, value: 365)],
        typeName: LocalizationID(id: 700),
        description: LocalizationID(id: 705),
        requiredSkills: [pb.Type_SkillRequirement(skillTypeId: 3327, level: 1)],
        groupId: 25,
        metaGroupId: 1,
        published: true,
      )
      ..types[1001] = pb.Type(
        typeId: 1001,
        typeName: LocalizationID(id: 701),
        groupId: 46,
        metaGroupId: 1,
        published: true,
      )
      ..types[1002] = pb.Type(
        typeId: 1002,
        typeName: LocalizationID(id: 702),
        groupId: 46,
        metaGroupId: 2,
        published: true,
      )
      ..types[1003] = pb.Type(
        typeId: 1003,
        typeName: LocalizationID(id: 703),
        groupId: 46,
        metaGroupId: 4,
        published: true,
      )
      ..types[1004] = pb.Type(
        typeId: 1004,
        typeName: LocalizationID(id: 704),
        groupId: 47,
        metaGroupId: 1,
        published: true,
      );
    collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    localization = _FakeLocalizationDbService();
  });

  tearDown(() async {
    await localization.close();
    await temp.delete(recursive: true);
  });

  Future<void> pumpPage(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
    Locale locale = const Locale("en"),
    bool modelAvailable = false,
    Widget home = const MultipurposeTypeDatabasePage(),
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingServiceProvider.overrideWith(
            () => _TestAppSettingService(AppSettingService.appSetting),
          ),
          repoCollectionProvider.overrideWith((_) => collectionAvailable ? collection : null),
          localizationDbServiceProvider.overrideWith((_) async => localization),
          modelAssetServiceProvider.overrideWith(
            (_) async => modelAvailable ? _AvailableModelAssetService() : null,
          ),
          dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
          marketPriceServerProvider.overrideWith((_) async => MarketServer.tranquility),
          marketQuoteProvider(
            587,
          ).overrideWith((_) async => const TypePriceEstimate(sell: 12.34, buy: 10.25)),
          fitProvider("test").overrideWithValue(
            FitServiceState.loaded(
              status: FitServiceStatus.loaded(lastSync: DateTime(2026)),
              fit: FitStorage.empty(
                const FitMetadata(
                  fitId: "test",
                  shipTypeId: 587,
                  name: "Test fit",
                  lastModified: 0,
                  description: "",
                  checkoutRef: CheckoutRef(checkoutId: "test", serverId: "test"),
                ),
                fit.Ship(typeId: 587),
              ),
            ),
          ),
          nativeEmulatedShipProvider("test").overrideWithValue(_EmulatedShip()),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: locale,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Widget inspectShip({
    Widget? dynamicEditor,
    Widget? spoolEditor,
    bool onlyAttributes = false,
    String? origin,
  }) {
    final type = collection.getType(587)!.deepCopy();
    if (onlyAttributes) {
      type.requiredSkills.clear();
    } else {
      type.traitSections.add(pb.Type_TraitSection(kind: pb.Type_TraitSectionKind.ROLE));
    }
    return MultipurposeItemDetailPage((
      title: "Rifter",
      type: type,
      fitReference: null,
      description: "A fast frigate. " * (onlyAttributes ? 20 : 200),
      attributes: [
        for (var i = 0; i < 100; i++)
          InspectableAttribute(
            attributeId: i,
            attribute: null,
            displayName: "Value $i",
            staticValue: i.toDouble(),
            unit: null,
          ),
      ],
      dynamicEditor: dynamicEditor,
      spoolEditor: spoolEditor,
    ), origin: origin);
  }

  testWidgets("independent reading positions, anchors and navigation survive reflow", (
    tester,
  ) async {
    await pumpPage(tester, const Size(1280, 720), home: inspectShip());
    expect(find.text("Role Bonuses", findRichText: true), findsOneWidget);
    final title = tester.getRect(find.text("Rifter"));
    final overview = find.byType(CustomScrollView).first;
    final examination = find.byType(CustomScrollView).last;
    final nav = tester.getRect(find.text("Attributes"));
    await tester.drag(overview, const Offset(0, -220));
    await tester.pumpAndSettle();
    final description = tester.getRect(find.text("DESCRIPTION"));
    await tester.tap(find.text("Attributes"));
    await tester.pumpAndSettle();
    await tester.drag(examination, const Offset(0, -340));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text("Rifter")), title);
    expect(tester.getRect(find.text("Attributes").first), nav);
    expect(tester.getRect(find.text("DESCRIPTION")), description);
    final row = tester.getRect(find.text("Value 7"));
    await tester.tap(find.text("Skills"));
    await tester.pumpAndSettle();
    expect(find.text("Value 7"), findsNothing);
    await tester.tap(find.text("Attributes"));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text("Value 7")), row);
    tester.view.physicalSize = const Size(940, 720);
    await tester.pumpAndSettle();
    expect(find.byType(ConsolePanel), findsNWidgets(2));
    expect(find.widgetWithText(TabBar, "Overview"), findsNothing);
    expect(find.widgetWithText(TabBar, "Attributes"), findsOneWidget);
    expect(find.text("Value 7").hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(find.text("Value 7").hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text("Overview"));
    await tester.tap(find.text("Overview"));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1280, 720);
    await tester.pumpAndSettle();
    expect(find.text("Value 7").hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(find.text("Value 7"), findsNothing);
    expect(find.text("Description"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a lone item perspective joins the overview without losing the opened row", (
    tester,
  ) async {
    await pumpPage(tester, const Size(1280, 720), home: inspectShip(onlyAttributes: true));
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeItemDetailPage)),
      listen: false,
    );
    scope
        .read(appSettingServiceProvider.notifier)
        .update((s) => s.copyWith(presentation: AppPresentation.multipurpose));
    expect(find.byType(TabBar), findsNothing);
    final attribute = find.text("Value 37");
    await tester.scrollUntilVisible(attribute, 320, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(attribute);
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeAttributeDetailPage), findsOneWidget);
    tester.view.physicalSize = const Size(360, 600);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(Scrollable), findsOneWidget);
    expect(attribute.hitTestable(), findsOneWidget);
  });

  testWidgets("conditional editors retain drafts when hidden and moved", (tester) async {
    await pumpPage(
      tester,
      const Size(1360, 800),
      home: inspectShip(
        dynamicEditor: const TextField(),
        spoolEditor: const Text("Spool controls"),
      ),
    );
    await tester.tap(find.text("Dynamic"));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), "42");
    await tester.tap(find.text("Spool"));
    await tester.pumpAndSettle();
    expect(find.text("Spool controls"), findsOneWidget);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(find.text("Spool controls"), findsOneWidget);
    await tester.tap(find.text("Dynamic"));
    await tester.pumpAndSettle();
    expect(find.text("42"), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 720);
    await tester.pumpAndSettle();
    expect(find.text("42"), findsOneWidget);
  });

  testWidgets("sparse items omit absent perspectives and redundant navigation", (tester) async {
    await pumpPage(
      tester,
      const Size(1280, 800),
      home: MultipurposeItemDetailPage((
        title: "Armor Plate",
        type: collection.getType(1004)!,
        description: null,
        fitReference: null,
        attributes: const <InspectableAttribute>[],
        dynamicEditor: null,
        spoolEditor: null,
      )),
    );
    expect(find.byType(ConsolePanel), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.text("1004"), findsOneWidget);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.widgetWithText(AppBar, "Armor Plate"), findsOneWidget);
    expect(find.byKey(const ValueKey("workspace-compact-identity")), findsNothing);
    expect(find.text("1004"), findsOneWidget);
  });

  testWidgets("identity, perspective styling and overview order follow the inspector design", (
    tester,
  ) async {
    data.ships[587] = fit.Ship(typeId: 587, highSlots: 3, turretSlots: 2);
    collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    await pumpPage(
      tester,
      const Size(390, 844),
      modelAvailable: true,
      home: inspectShip(origin: "Item Database"),
    );

    final compactIdentity = find.byKey(const ValueKey("workspace-compact-identity"));
    expect(find.widgetWithText(AppBar, "Rifter"), findsOneWidget);
    expect(find.widgetWithText(AppBar, "Item Database"), findsNothing);
    expect(compactIdentity, findsNothing);
    expect(find.text("Rifter"), findsOneWidget);
    expect(find.text("Ship · Frigate · Minmatar · Tech I"), findsNothing);
    expect(find.byType(EveIcon), findsNothing);
    expect(
      find.descendant(of: find.byType(Inspector), matching: find.byType(EveIcon)),
      findsNothing,
    );
    expect(find.widgetWithIcon(IconButton, Icons.threed_rotation), findsNothing);
    expect(tester.widget<Text>(find.text("Market Center")).style?.fontSize, 14);
    expect(tester.widget<Text>(find.text("Description")).style?.fontSize, 14);

    void expectOrdered(List<String> labels) {
      for (var i = 0; i < labels.length - 1; i++) {
        expect(
          tester.getTopLeft(find.text(labels[i])).dy,
          lessThan(tester.getTopLeft(find.text(labels[i + 1])).dy),
          reason: "${labels[i]} must precede ${labels[i + 1]}",
        );
      }
    }

    expectOrdered(["3D Model", "Market Center", "Description", "Fitting", "Classification"]);

    tester.view.physicalSize = const Size(800, 844);
    await tester.pumpAndSettle();
    final compactTabs = tester.widget<TabBar>(find.byType(TabBar));
    expect(compactTabs.isScrollable, isFalse);
    expect(compactTabs.tabAlignment, TabAlignment.fill);
    expect(compactTabs.dividerColor, isNotNull);
    expect(find.byIcon(Icons.layers_outlined), findsNothing);
    expect(
      tester.getCenter(find.text("Skills")).dx,
      greaterThan(tester.getTopLeft(find.byType(TabBar)).dx + 800 * .7),
    );

    tester.view.physicalSize = const Size(1120, 800);
    await tester.pumpAndSettle();
    final wideTabs = tester.widget<TabBar>(find.byType(TabBar));
    expect(wideTabs.isScrollable, isFalse);
    expect(find.byType(EveIcon), findsOneWidget);
    expect(wideTabs.tabAlignment, TabAlignment.fill);
    expect(wideTabs.dividerColor, isNotNull);
    expect(
      tester.getTopLeft(find.byType(TabBar)).dy,
      tester.getTopLeft(find.byType(ConsolePanel).last).dy,
    );
    expect(find.byIcon(Icons.layers_outlined), findsOneWidget);
    expect(find.byIcon(Icons.bar_chart), findsOneWidget);
    expect(find.byIcon(Icons.school_outlined), findsOneWidget);
    expect(tester.widget<Text>(find.text("Overview")).style?.fontSize, 24);
    expect(tester.widget<Text>(find.text("MARKET CENTER")).style?.fontSize, 14);
    expect(tester.widget<Text>(find.text("DESCRIPTION")).style?.fontSize, 14);
    expect(
      find.descendant(of: find.byType(ConsolePanel).first, matching: find.byType(Divider)),
      findsOneWidget,
    );

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(compactIdentity, findsNothing);
    expect(find.widgetWithIcon(IconButton, Icons.threed_rotation), findsNothing);
    expect(find.byIcon(Icons.layers_outlined), findsOneWidget);
    expect(find.byIcon(Icons.bar_chart), findsOneWidget);
    expect(find.byIcon(Icons.school_outlined), findsOneWidget);
    expect(find.byKey(const ValueKey("inspector-selection-indicator")), findsOneWidget);
    expectOrdered(["3D Model", "MARKET CENTER", "DESCRIPTION", "FITTING", "Type ID"]);
    expect(tester.takeException(), isNull);
  });

  testWidgets("short Chinese inspector keeps the working area reachable at large scale", (
    tester,
  ) async {
    await pumpPage(
      tester,
      const Size(900, 320),
      home: inspectShip(),
      textScale: 1.8,
      locale: const Locale("zh"),
    );
    expect(find.byType(ConsolePanel), findsNWidgets(2));
    expect(find.widgetWithText(TabBar, "特性"), findsOneWidget);
    await tester.tap(find.text("属性"));
    await tester.pumpAndSettle();
    expect(find.text("Value 0").hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(360, 320);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TabBar, "概览"), findsOneWidget);
    expect(find.text("Value 0").hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("wide tree expands categories and opens group items", (tester) async {
    await pumpPage(tester, const Size(1280, 900));
    expect(find.byKey(const ValueKey("type-database-sidebar")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-wide-category-list")), findsOneWidget);
    expect(find.text("Item Database"), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-tree-group-25")), findsNothing);

    await tester.tap(find.byKey(const ValueKey("type-database-tree-toggle-6")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-tree-group-25")), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("type-database-tree-category-6")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-group-25")), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("type-database-detail-group-25")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-type-587")), findsOneWidget);
    expect(find.text("Rifter"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("tree ink covers the leading area while the chevron only expands", (tester) async {
    await pumpPage(tester, const Size(1280, 900));
    final toggle = find.byKey(const ValueKey("type-database-tree-toggle-6"));
    final leading = tester.getCenter(toggle);
    final category = find.byKey(const ValueKey("type-database-tree-category-6"));
    final ink = find.descendant(of: category, matching: find.byType(InkWell)).first;
    expect(tester.getRect(ink).left, tester.getRect(toggle).left);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-wide-category-list")), findsOneWidget);
    final group = find.byKey(const ValueKey("type-database-tree-group-25"));
    await tester.tapAt(Offset(leading.dx, tester.getCenter(group).dy));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-type-587")), findsOneWidget);
  });

  testWidgets("desktop keeps results beside the ship and restores the browse tree on Back", (
    tester,
  ) async {
    data.ships[587] = fit.Ship(typeId: 587, highSlots: 3, mediumSlots: 3, lowSlots: 4, rigSlots: 3);
    collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    await pumpPage(
      tester,
      const Size(1440, 900),
      home: const Scaffold(
        body: DestinationScope(active: true, showBack: true, child: MultipurposeTypeDatabasePage()),
      ),
    );
    final sidebar = find.byKey(const ValueKey("type-database-sidebar"));
    final item = find.byKey(const ValueKey("type-database-detail-type-587"));
    for (final id in [6, 7]) {
      await tester.tap(find.byKey(ValueKey("type-database-tree-toggle-$id")));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey("type-database-wide-category-list")), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("type-database-tree-group-25")));
    await tester.pumpAndSettle();
    expect(find.text("1 item"), findsOneWidget);
    expect(find.text("High"), findsOneWidget);
    expect(find.descendant(of: item, matching: find.text("4")), findsOneWidget);
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(sidebar, findsNothing);
    expect(find.byType(DesktopPane), findsOneWidget);
    final back = find.ancestor(
      of: find.text("Back to results"),
      matching: find.bySubtype<TextButton>(),
    );
    expect(find.descendant(of: back, matching: find.byType(BackButtonIcon)), findsOneWidget);
    final pane = tester.getRect(find.byType(MultipurposeItemDetailPage));
    expect(tester.getRect(back).left, greaterThan(pane.left));
    expect(tester.getRect(back).top, greaterThan(pane.top));
    expect(
      tester.getRect(item).right,
      lessThan(tester.getRect(find.byType(MultipurposeItemDetailPage)).left),
    );
    expect(find.text("High"), findsNothing);
    expect(find.text("Overview"), findsOneWidget);
    expect(find.text("Lowest sell"), findsOneWidget);
    expect(find.text("Maximum velocity"), findsNothing);
    await tester.tap(find.text("Attributes"));
    await tester.pumpAndSettle();
    expect(find.text("Lowest sell"), findsNothing);
    expect(find.text("Maximum velocity"), findsOneWidget);
    await tester.tap(find.text("Skills"));
    await tester.pumpAndSettle();
    expect(find.text("Maximum velocity"), findsNothing);
    tester.view.physicalSize = const Size(940, 700);
    await tester.pumpAndSettle();
    expect(item.hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(sidebar, findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-tree-group-46")), findsOneWidget);
    expect(item.hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip("Collapse all"));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-tree-group-25")), findsNothing);
    expect(item, findsOneWidget);
  });

  testWidgets("reselecting the compact category returns to its groups", (tester) async {
    await pumpPage(tester, const Size(390, 844));
    await tester.tap(find.byKey(const ValueKey("type-database-compact-category-7")));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("Afterburner"));
    await tester.pumpAndSettle();
    expect(find.text("Alpha Afterburner"), findsOneWidget);
    await tester.tap(find.byIcon(Icons.category_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-category-7")));
    await tester.pumpAndSettle();
    expect(find.byType(GroupListTile), findsNWidgets(2));
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-group-46")), findsOneWidget);
  });

  testWidgets("an empty meta filter can be cleared without losing the group", (tester) async {
    await pumpPage(tester, const Size(1440, 900));
    await tester.tap(find.byKey(const ValueKey("type-database-tree-category-6")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-tree-group-25")));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, "Faction"));
    await tester.pumpAndSettle();
    expect(find.text("No matching items"), findsOneWidget);
    expect(find.text("0 items"), findsOneWidget);
    await tester.tap(find.text("Clear filters"));
    await tester.pumpAndSettle();
    expect(find.text("Rifter"), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-breadcrumb-group")), findsOneWidget);
  });

  testWidgets("scaled Chinese detail can replace the results and return to them", (tester) async {
    await pumpPage(tester, const Size(920, 650), textScale: 1.6, locale: const Locale("zh"));
    await tester.tap(find.byKey(const ValueKey("type-database-tree-category-6")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-tree-group-25")));
    await tester.pumpAndSettle();
    final item = find.byKey(const ValueKey("type-database-detail-type-587"));
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(item, findsNothing);
    await tester.tap(find.text("返回列表"));
    await tester.pumpAndSettle();
    expect(item.hitTestable(), findsOneWidget);
  });

  testWidgets("retained database query replaces stale hits after collection reload", (
    tester,
  ) async {
    await pumpPage(tester, const Size(390, 844));
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeTypeDatabasePage)),
      listen: false,
    );
    await tester.enterText(find.byType(TextField), "Rifter");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-compact-type-587")), findsOneWidget);
    await tester.enterText(find.byType(TextField), "Armor");
    collectionAvailable = false;
    scope.invalidate(repoCollectionProvider);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    collectionAvailable = true;
    scope.invalidate(repoCollectionProvider);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text("Armor Plate"), findsOneWidget);
    expect(find.text("Rifter"), findsNothing);
  });

  testWidgets("browse group and category history follow both layouts", (tester) async {
    await pumpPage(tester, const Size(1280, 900));
    await tester.tap(find.byKey(const ValueKey("type-database-tree-category-7")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-detail-group-46")));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text("Alpha Afterburner"), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("Armor"));
    await tester.pumpAndSettle();
    expect(find.text("Armor Plate"), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-type-1004")), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CategoryNameText).last);
    await tester.pumpAndSettle();
    expect(find.byType(GroupListTile), findsNWidgets(2));
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-wide-group-list")), findsOneWidget);
  });

  testWidgets("compact search results and query survive adaptive resizing", (tester) async {
    await pumpPage(tester, const Size(390, 844));
    expect(find.byKey(const ValueKey("type-database-compact-category-list")), findsOneWidget);
    expect(find.widgetWithText(FilterChip, "Tech Tree"), findsOneWidget);
    for (final chip in tester.renderObjectList<RenderBox>(find.byType(FilterChip))) {
      expect(chip.size.shortestSide, greaterThanOrEqualTo(kMinInteractiveDimension));
    }

    await tester.enterText(find.byType(TextField), "Afterburner");
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-compact-type-1001")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-compact-type-1002")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-compact-type-1003")), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-wide-flat-list")), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "Afterburner");
    expect(find.byKey(const ValueKey("type-database-detail-type-1001")), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "Afterburner");
    await tester.tap(find.byTooltip("Clear search"));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-compact-category-list")), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("search debounce survives a compact-wide resize", (tester) async {
    await pumpPage(tester, const Size(390, 844));
    await tester.enterText(find.byType(TextField), "Afterburner");
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("type-database-wide-flat-list")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-detail-type-1001")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-detail-type-1002")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-detail-type-1003")), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "Afterburner");
    expect(tester.takeException(), isNull);
  });

  testWidgets("search result and tree anchors survive inspection and resize", (tester) async {
    for (var i = 0; i < 80; i++) {
      data.types[2000 + i] = pb.Type(
        typeId: 2000 + i,
        typeName: LocalizationID(id: 800 + i),
        groupId: 46,
        metaGroupId: 1,
        published: true,
      );
    }
    collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    await pumpPage(tester, const Size(1280, 720));
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeTypeDatabasePage)),
      listen: false,
    );
    scope
        .read(appSettingServiceProvider.notifier)
        .update((s) => s.copyWith(presentation: AppPresentation.multipurpose));
    await tester.tap(find.byKey(const ValueKey("type-database-tree-toggle-7")));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), "localized");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final tree = find.byKey(const ValueKey("type-database-tree-category-7"));
    expect(find.byKey(const ValueKey("type-database-tree-group-46")), findsNothing);
    final treeRect = tester.getRect(tree);
    final sortRect = tester.getRect(find.text("Default order"));
    final row = find.text("Long localized module 35");
    await tester.scrollUntilVisible(
      row,
      320,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey("type-database-wide-flat-list")),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(tree), treeRect);
    expect(tester.getRect(find.text("Default order")), sortRect);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeItemDetailPage), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-wide-flat-list")), findsOneWidget);
    expect(tree, findsNothing);
    tester.view.physicalSize = const Size(360, 740);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "localized");
    expect(row.hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 720);
    await tester.pumpAndSettle();
    expect(tree, findsOneWidget);
    expect(row.hitTestable(), findsOneWidget);
    await tester.enterText(find.byType(TextField), "");
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-tree-group-46")), findsOneWidget);
  });

  testWidgets("flat search keeps category scope after selecting a group", (tester) async {
    await pumpPage(tester, const Size(1280, 900));
    await tester.tap(find.byKey(const ValueKey("type-database-tree-category-7")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-detail-group-46")));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), "Armor Plate");
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-type-1004")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-detail-type-1001")), findsNothing);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-compact-type-1004")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-compact-type-1001")), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("wide results support localized name sorting and meta filters", (tester) async {
    await pumpPage(tester, const Size(1280, 900));
    await tester.tap(find.byKey(const ValueKey("type-database-tree-category-7")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-detail-group-46")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-breadcrumb-group")), findsOneWidget);

    await tester.tap(find.text("Default order"));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-sort-TypeSortKey.name")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-breadcrumb-group")), findsNothing);
    final alpha = find.text("Alpha Afterburner");
    final zulu = find.text("Zulu Afterburner");
    expect(alpha, findsOneWidget);
    expect(zulu, findsOneWidget);
    expect(tester.getTopLeft(alpha).dy, lessThan(tester.getTopLeft(zulu).dy));

    await tester.tap(find.byKey(const ValueKey("type-database-sort-direction")));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(alpha).dy, greaterThan(tester.getTopLeft(zulu).dy));

    await tester.tap(find.widgetWithText(FilterChip, "Faction"));
    await tester.pumpAndSettle();
    expect(find.text("Federal Afterburner"), findsOneWidget);
    expect(alpha, findsNothing);
    expect(zulu, findsNothing);
    await tester.tap(find.widgetWithText(FilterChip, "All"));
    await tester.pumpAndSettle();
    expect(alpha, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("compact category drilldown opens the standard item detail", (tester) async {
    await pumpPage(tester, const Size(390, 844));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeTypeDatabasePage)),
      listen: false,
    );
    container
        .read(appSettingServiceProvider.notifier)
        .update((s) => s.copyWith(presentation: AppPresentation.multipurpose));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("type-database-compact-category-6")));
    await tester.pumpAndSettle();
    expect(find.byType(GroupListTile), findsOneWidget);
    await tester.tap(find.byType(GroupListTile));
    await tester.pumpAndSettle();
    expect(find.byType(TypeListTile), findsOneWidget);
    expect(find.text("Rifter"), findsOneWidget);
    await tester.tap(find.byType(TypeListTile));
    await tester.pumpAndSettle();
    expect(find.byType(ItemDetailPage), findsOneWidget);
    expect(find.byType(MultipurposeItemDetailPage), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(EveIcon)), findsNothing);
    expect(find.widgetWithText(AppBar, "Rifter"), findsOneWidget);
    expect(find.widgetWithText(AppBar, "Item Database"), findsNothing);
    expect(find.text("Rifter"), findsOneWidget);
    expect(
      tester.getCenter(find.text("Lowest sell")).dy,
      lessThan(tester.getCenter(find.text("Highest buy")).dy),
    );
    expect(
      tester.getTopRight(find.text("12.34 ISK")).dx,
      tester.getTopRight(find.text("10.25 ISK")).dx,
    );
    expect(
      find.descendant(of: find.byType(Inspector), matching: find.byType(EveIcon)),
      findsNothing,
    );
    expect(find.byKey(const ValueKey("workspace-compact-identity")), findsNothing);
    expect(find.byType(TabBar), findsOneWidget);
    await tester.tap(find.text("Attributes"));
    await tester.pumpAndSettle();
    expect(find.text("Maximum velocity"), findsOneWidget);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(find.text("587"), findsOneWidget);
    expect(find.widgetWithText(AppBar, "Item Database"), findsOneWidget);
    expect(find.text("Rifter"), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    final info = find.byType(ConsolePanel).first;
    final examination = find.byType(ConsolePanel).last;
    expect(find.byType(ConsolePanel), findsNWidgets(2));
    for (final label in ["Skills", "Maximum velocity"]) {
      expect(find.descendant(of: examination, matching: find.text(label)), findsOneWidget);
    }
    expect(tester.getTopRight(info).dx, lessThan(tester.getTopLeft(examination).dx));
    final wideContent = find.byType(Inspector);
    expect(tester.getSize(wideContent).width, 1080);
    expect(tester.getCenter(wideContent).dx, 600);
    expect(tester.getTopLeft(info).dx, tester.getTopLeft(wideContent).dx);
    tester.view.physicalSize = const Size(1600, 800);
    await tester.pumpAndSettle();
    expect(tester.getSize(wideContent).width, 1100);
    expect(tester.getCenter(wideContent).dx, 800);
    final itemPanelLeft = tester.getTopLeft(info).dx;
    expect(itemPanelLeft, tester.getTopLeft(wideContent).dx);
    expect(find.byType(Scrollable), findsNWidgets(2));
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    // The painted tile's outer padding belongs to the same InkWell as its label.
    final left = tester.getTopLeft(find.text("Maximum velocity")).dx - 16;
    await tester.tapAt(Offset(left + 2, tester.getCenter(find.text("Maximum velocity")).dy));
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeAttributeDetailPage), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.textContaining("No fit-aware"), findsOneWidget);
    final chainLeft = tester.getTopLeft(find.textContaining("No fit-aware")).dx;
    expect(tester.getTopRight(find.text("DESCRIPTION")).dx, lessThan(chainLeft));
    expect(tester.getTopRight(find.text("TYPE")).dx, lessThan(chainLeft));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text("Maximum velocity"), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-detail-type-587")), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const ValueKey("type-database-sidebar"))).dx,
      itemPanelLeft,
    );
  });

  testWidgets("legacy keeps its detail panes and long press navigation", (tester) async {
    await pumpPage(tester, const Size(390, 844), home: const ItemDetailPage(typeId: 587));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ItemDetailPage)),
      listen: false,
    );
    container
        .read(appSettingServiceProvider.notifier)
        .update((s) => s.copyWith(presentation: AppPresentation.legacy));
    await tester.pumpAndSettle();
    expect(find.byType(LegacyItemDetailPage), findsOneWidget);
    await tester.tap(find.text("Attributes"));
    await tester.pumpAndSettle();
    await tester.longPress(find.text("Maximum velocity"));
    await tester.pumpAndSettle();
    expect(find.byType(LegacyAttributeDetailPage), findsOneWidget);
  });

  testWidgets("fit reference follows a long chain and returns to the reflowed modifier", (
    tester,
  ) async {
    await pumpPage(
      tester,
      const Size(1200, 620),
      home: const ItemDetailPage(
        typeId: 587,
        origin: "Test fit",
        fitReference: ItemDetailFitReference.hull(fitId: "test"),
      ),
    );
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(ItemDetailPage)),
      listen: false,
    );
    scope
        .read(appSettingServiceProvider.notifier)
        .update((s) => s.copyWith(presentation: AppPresentation.multipurpose));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, "Test fit"), findsOneWidget);
    await tester.tap(find.text("Maximum velocity"));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, "Rifter"), findsOneWidget);
    final value = tester.getRect(find.text("365"));
    final modifier = find.text("+16.00%");
    await tester.scrollUntilVisible(modifier, 240, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text("365")), value);
    await tester.tap(modifier);
    await tester.pumpAndSettle();
    expect(find.text("Applied After Penalty"), findsOneWidget);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(modifier.hitTestable(), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text("Maximum velocity").hitTestable(), findsOneWidget);
  });

  testWidgets("modifier opens a separate calculation and returns to the chain", (tester) async {
    await pumpPage(
      tester,
      const Size(360, 720),
      textScale: 1.3,
      home: MultipurposeAttributeDetailPage((
        title: "Maximum velocity",
        typeId: 587,
        attributeId: 37,
        attribute: collection.getDogmaAttribute(37),
        unit: null,
        staticValue: 365,
        fit: null,
        emulated: null,
        current: native.Attribute(
          baseValue: 365,
          value: 404.639,
          buffs: Int32List(0),
          trackedModifiers: const [
            native.ModifierTracker(
              source: native.ModifierSource.effect(
                native.Effect(
                  operator_: native.EffectOperator.postPercent,
                  penalty: true,
                  source: native.FitObject.ship(),
                  sourceCategory: native.EffectCategory.passive,
                  sourceAttributeId: 37,
                ),
              ),
              originalValue: 12.5,
              normalizedValue: 0.125,
              penalizedValue: 0.1086,
            ),
          ],
        ),
      )),
    );
    expect(find.byType(TabBar), findsNothing);
    expect(
      tester.getTopLeft(find.text("Effect Chain")).dy,
      greaterThan(tester.getBottomLeft(find.text("Type")).dy),
    );
    await tester.ensureVisible(find.text("+10.86%"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("+10.86%"));
    await tester.pumpAndSettle();
    expect(find.text("Transformed"), findsOneWidget);
    tester.view.physicalSize = const Size(1050, 800);
    await tester.pumpAndSettle();
    expect(find.text("Source"), findsOneWidget);
    expect(find.text("Applied After Penalty"), findsOneWidget);
    expect(find.text("+12.50%"), findsNWidgets(2));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text("+10.86%"), findsOneWidget);
    expect(find.text("Transformed"), findsNothing);
  });

  testWidgets("wide and compact layouts avoid overflow with larger text", (tester) async {
    await pumpPage(tester, const Size(900, 320), textScale: 1.8);
    expect(find.byKey(const ValueKey("type-database-sidebar")), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(360, 320);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-compact-category-list")), findsOneWidget);
    expect(find.byType(CategoryListTile).first.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("presentation selector keeps legacy and multipurpose pages independent", (
    tester,
  ) async {
    await pumpPage(tester, const Size(1280, 900), home: const TypeDatabasePage());
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TypeDatabasePage)),
      listen: false,
    );
    void select(AppPresentation presentation) => container
        .read(appSettingServiceProvider.notifier)
        .update((setting) => setting.copyWith(presentation: presentation));

    select(AppPresentation.multipurpose);
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeTypeDatabasePage), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-sidebar")), findsOneWidget);

    select(AppPresentation.legacy);
    await tester.pumpAndSettle();
    expect(find.byType(LegacyTypeDatabasePage), findsOneWidget);
    expect(find.byType(MultipurposeTypeDatabasePage), findsNothing);
    expect(find.byKey(const ValueKey("type-database-sidebar")), findsNothing);
    expect(find.byType(CategoryListTile), findsNWidgets(2));

    select(AppPresentation.multipurpose);
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeTypeDatabasePage), findsOneWidget);
    expect(find.byType(LegacyTypeDatabasePage), findsNothing);

    select(AppPresentation.legacy);
    await tester.pumpAndSettle();
    expect(find.byType(LegacyTypeDatabasePage), findsOneWidget);
  });
}
