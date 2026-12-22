@TestOn("vm")
library;

import "dart:io";

import "package:efa_proto/categories.pb.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/groups.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/meta_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:efa_proto/utils.pb.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/page.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

const _names = {
  600: "Ship",
  610: "Frigate",
  620: "Tech I",
  700: "Rifter",
  701: "Punisher",
  702: "Amarr Shuttle",
  703: "Ships",
  704: "Frigates",
  705: "Destroyers",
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
    final normalized = query.trim().toLowerCase();
    final hits = _names.entries.where((entry) {
      return entry.value.toLowerCase().contains(normalized);
    });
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
  late LocalizationDbService localization;

  setUp(() async {
    temp = Directory.systemTemp.createTempSync("efa_fit_creation_");
    PathProvider.appSupportPath = temp.path;
    await AppSettingService.init();
    final data = Collection()
      ..categories[6] = Category(categoryId: 6, categoryName: LocalizationID(id: 600))
      ..groups[25] = Group(groupId: 25, categoryId: 6, groupName: LocalizationID(id: 610))
      ..metaGroups[1] = MetaGroup(metaGroupId: 1, metaGroupName: LocalizationID(id: 620))
      ..marketGroups[4] = MarketGroup(
        marketGroupId: 4,
        marketGroupName: LocalizationID(id: 703),
        groups: [5, 6],
        types: [608],
      )
      ..marketGroups[5] = MarketGroup(
        marketGroupId: 5,
        parentGroupId: 4,
        marketGroupName: LocalizationID(id: 704),
        types: [587],
      )
      ..marketGroups[6] = MarketGroup(
        marketGroupId: 6,
        parentGroupId: 4,
        marketGroupName: LocalizationID(id: 705),
        types: [597],
      )
      ..types[587] = pb.Type(
        typeId: 587,
        typeName: LocalizationID(id: 700),
        groupId: 25,
        marketGroupId: 5,
        metaGroupId: 1,
        published: true,
      )
      ..types[597] = pb.Type(
        typeId: 597,
        typeName: LocalizationID(id: 701),
        groupId: 25,
        marketGroupId: 6,
        metaGroupId: 1,
        published: true,
      )
      ..types[608] = pb.Type(
        typeId: 608,
        typeName: LocalizationID(id: 702),
        groupId: 25,
        marketGroupId: 4,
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
    Widget home = const MultipurposeFitCreationPage(),
    FitRegistry? fitRegistry,
    AppRouter? router,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    final initial = AppSettingService.appSetting.copyWith(
      presentation: AppPresentation.multipurpose,
      shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingServiceProvider.overrideWith(() => _TestAppSettingService(initial)),
          repoCollectionProvider.overrideWithValue(collection),
          localizationDbServiceProvider.overrideWith((_) async => localization),
          dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
          if (fitRegistry != null) fitRegistryManagerProvider.overrideWithValue(fitRegistry),
        ],
        child: router == null
            ? MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale("en"),
                home: home,
              )
            : MaterialApp.router(
                routerConfig: router.config(includePrefixMatches: false),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale("en"),
              ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("original list shows all market branches and honors the display setting", (
    tester,
  ) async {
    await pumpPage(tester, const Size(1280, 800));
    expect(find.byType(MarketGroupListTile), findsNWidgets(2));
    expect(find.text("Frigates"), findsOneWidget);
    expect(find.text("Destroyers"), findsOneWidget);
    expect(find.byType(TypeListTile), findsOneWidget);
    expect(find.text("Amarr Shuttle"), findsOneWidget);
    expect(find.byType(ConsolePanel), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeFitCreationPage)),
      listen: false,
    );
    void select(TypeListDisplayVariant variant) => container
        .read(appSettingServiceProvider.notifier)
        .update((setting) => setting.copyWith(shipSelectListDisplayVariant: variant));

    select(TypeListDisplayVariant.category);
    await tester.pumpAndSettle();
    expect(find.byType(GroupListTile), findsOneWidget);
    expect(find.byType(MarketGroupListTile), findsNothing);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byType(GroupListTile), findsOneWidget);
    expect(find.byType(ConsolePanel), findsNothing);

    select(TypeListDisplayVariant.marketGroup);
    await tester.pumpAndSettle();
    expect(find.byType(MarketGroupListTile), findsNWidgets(2));
    expect(find.byType(TypeListTile), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("original drilldown opens naming and returns to the same list on both layouts", (
    tester,
  ) async {
    for (final size in [const Size(390, 844), const Size(1280, 800)]) {
      final router = AppRouter();
      addTearDown(router.dispose);
      router.routeInfoProvider(
        initialRouteInformation: RouteInformation(uri: Uri.parse("/workspace/create-fit")),
      );
      await pumpPage(
        tester,
        size,
        router: router,
        fitRegistry: FitRegistry(fits: IMap()),
      );
      await tester.tap(find.byType(MarketGroupListTile).first);
      await tester.pumpAndSettle();
      expect(find.byType(TypeListTile), findsOneWidget);
      expect(find.text("Rifter"), findsOneWidget);

      await tester.tap(find.byType(TypeListTile));
      await tester.pumpAndSettle();
      expect(router.current.name, FitCreationDetailsRoute.name);
      expect(find.byType(MultipurposeFitCreationDetailsPage), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(router.current.name, FitCreationRoute.name);
      expect(find.byType(TypeListTile), findsOneWidget);
      expect(find.text("Rifter"), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets("fit naming remains separate from fit editing and validates its name", (
    tester,
  ) async {
    const existing = FitMetadata(
      fitId: "existing",
      shipTypeId: 587,
      name: "Rifter / Scout",
      lastModified: 0,
      description: "",
      checkoutRef: CheckoutRef(checkoutId: "test", serverId: "test"),
    );
    await pumpPage(
      tester,
      const Size(390, 844),
      home: const MultipurposeFitCreationDetailsPage(shipId: 587),
      fitRegistry: FitRegistry(fits: IMap({"existing": existing})),
    );
    expect(find.text("Rifter / Scout"), findsOneWidget);
    expect(find.text("Existing fits"), findsOneWidget);
    expect(find.text("You can rename the fit later."), findsNothing);
    expect(tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text, "New Fit 2");

    await tester.enterText(find.byType(TextFormField), "");
    await tester.tap(find.text("Create Fit"));
    await tester.pumpAndSettle();
    expect(find.text("Please enter fit name."), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(ConsolePanel), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text("Create New Fit")),
      findsOneWidget,
    );
    expect(find.descendant(of: find.byType(AppBar), matching: find.text("Rifter")), findsNothing);
    expect(find.text("Frigates"), findsNothing);

    final pageTitle = find.widgetWithText(Tooltip, "Create New Fit");
    final panel = find.byType(ConsolePanel);
    expect(tester.getTopLeft(pageTitle).dx, tester.getTopLeft(panel).dx);
    expect(tester.getSize(panel).width, EfaTokens.contentMaxWidth);
    expect(tester.takeException(), isNull);
  });
}
