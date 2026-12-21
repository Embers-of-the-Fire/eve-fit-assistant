@TestOn("vm")
library;

import "dart:io";
import "dart:typed_data";

import "package:efa_proto/categories.pb.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/dogma_attributes.pb.dart";
import "package:efa_proto/groups.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/meta_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:efa_proto/utils.pb.dart";
import "package:eve_fit_assistant/components/icon/eve_icon.dart";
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
import "package:eve_fit_assistant/presentations/multipurpose/item_detail/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/type_database/page.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

const _names = {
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

void main() {
  late Directory temp;
  late RepoCollectionService collection;
  late bool collectionAvailable;
  late LocalizationDbService localization;

  setUp(() async {
    collectionAvailable = true;
    temp = Directory.systemTemp.createTempSync("efa_type_database_");
    PathProvider.appSupportPath = temp.path;
    await AppSettingService.init();
    final data = Collection()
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
      ..marketGroups[6] = MarketGroup(marketGroupId: 6, marketGroupName: LocalizationID(id: 610))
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
          dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
          marketPriceServerProvider.overrideWith((_) async => MarketServer.tranquility),
          marketQuoteProvider(
            587,
          ).overrideWith((_) async => const TypePriceEstimate(sell: 12.34, buy: 10.25)),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale("en"),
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

  testWidgets("wide tree expands categories and opens group items", (tester) async {
    await pumpPage(tester, const Size(1280, 900));
    expect(find.byKey(const ValueKey("type-database-sidebar")), findsOneWidget);
    expect(find.byKey(const ValueKey("type-database-detail-panel")), findsOneWidget);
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
    expect(find.widgetWithText(ListTile, "Rifter"), findsOneWidget);
    expect(
      tester.getCenter(find.text("Lowest sell")).dy,
      lessThan(tester.getCenter(find.text("Highest buy")).dy),
    );
    expect(
      tester.getTopRight(find.text("12.34 ISK")).dx,
      tester.getTopRight(find.text("10.25 ISK")).dx,
    );
    expect(
      find.descendant(of: find.byType(TabBarView), matching: find.byType(EveIcon)),
      findsOneWidget,
    );
    expect(find.byType(TabBar), findsOneWidget);
    await tester.tap(find.text("Attributes"));
    await tester.pumpAndSettle();
    expect(find.text("Maximum velocity"), findsOneWidget);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(find.textContaining("Type ID 587"), findsOneWidget);
    expect(find.widgetWithText(AppBar, "Rifter"), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    final description = tester.getRect(find.text("DESCRIPTION"));
    expect(tester.getTopLeft(find.text("SKILLS")).dy, greaterThan(description.bottom));
    expect(tester.getTopLeft(find.text("ATTRIBUTES")).dx, greaterThan(description.right));
    final info = find.byKey(const ValueKey("item-info"));
    final infoWidth = tester.getSize(info).width;
    expect(infoWidth / tester.getSize(find.text("ATTRIBUTES")).width, closeTo(1.5, 0.01));
    final wideContent = find.byKey(const ValueKey("item-detail-wide-content"));
    expect(tester.getSize(wideContent).width, 1080);
    expect(tester.getCenter(wideContent).dx, 600);
    expect(tester.getTopLeft(info).dx, tester.getTopLeft(wideContent).dx);
    tester.view.physicalSize = const Size(1600, 800);
    await tester.pumpAndSettle();
    expect(tester.getSize(wideContent).width, 1100);
    expect(tester.getCenter(wideContent).dx, 800);
    final itemPanelLeft = tester.getTopLeft(info).dx;
    expect(itemPanelLeft, tester.getTopLeft(wideContent).dx);
    expect(find.byType(Scrollable), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    // The painted tile's outer padding belongs to the same InkWell as its label.
    final left = tester.getTopLeft(find.text("ATTRIBUTES")).dx;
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
    await pumpPage(tester, const Size(900, 800), textScale: 1.3);
    expect(find.byKey(const ValueKey("type-database-sidebar")), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(360, 720);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("type-database-compact-category-list")), findsOneWidget);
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
