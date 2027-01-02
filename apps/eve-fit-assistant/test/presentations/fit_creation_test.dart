@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:efa_error/efa_error.dart";
import "package:efa_proto/categories.pb.dart";
import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/groups.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/meta_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:efa_proto/utils.pb.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/fit_io/share_operation.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/legacy/create_fit/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/create_fit/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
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
  706: "Cruisers",
  707: "Maller",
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
    final hits = _names.entries.where((entry) => entry.value.toLowerCase().contains(normalized));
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

class _PendingFitManager extends FitManager {
  final pendingNewFit = Completer<(FitMetadata, FitStorage)>();

  @override
  Future<DateTime> build() async => DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<(FitMetadata, FitStorage)> newFit(int shipId, String name, {String? description}) =>
      pendingNewFit.future;
}

void main() {
  setUpAll(() {
    final logDir = Directory.systemTemp.createTempSync("efa_fit_creation_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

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
        groups: [7],
        types: [587],
      )
      ..marketGroups[6] = MarketGroup(
        marketGroupId: 6,
        parentGroupId: 4,
        marketGroupName: LocalizationID(id: 705),
        types: [597],
      )
      ..marketGroups[7] = MarketGroup(
        marketGroupId: 7,
        parentGroupId: 5,
        marketGroupName: LocalizationID(id: 706),
        types: [609],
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
      )
      ..types[609] = pb.Type(
        typeId: 609,
        typeName: LocalizationID(id: 707),
        groupId: 25,
        marketGroupId: 7,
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
    FitManager? fitManager,
    AppRouter? router,
    Locale locale = const Locale("en"),
    double textScale = 1,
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
          unreadAnnouncementCountProvider.overrideWithValue(0),
          fitShareEligibilityProvider.overrideWithValue(false),
          appSettingServiceProvider.overrideWith(() => _TestAppSettingService(initial)),
          repoCollectionProvider.overrideWithValue(collection),
          localizationDbServiceProvider.overrideWith((_) async => localization),
          dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
          fitRegistryManagerProvider.overrideWithValue(fitRegistry ?? FitRegistry(fits: IMap())),
          if (fitManager != null) fitManagerProvider.overrideWith(() => fitManager),
        ],
        child: router == null
            ? MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: locale,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: child!,
                ),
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

  Finder row(int id) => find.byKey(ValueKey("fit-creation-type-$id"));
  Finder group(int id) => find.byKey(ValueKey("fit-creation-tree-market-group-$id"));
  Finder getSearch() => find.byType(TextField).first;

  testWidgets("large Chinese text keeps the tree and ship reachable on a short desktop", (
    tester,
  ) async {
    const locale = Locale("zh");
    final loc = lookupAppLocalizations(locale);
    await pumpPage(tester, const Size(960, 540), locale: locale, textScale: 1.5);
    await tester.tap(find.byTooltip(loc.shipGroups));
    await tester.pumpAndSettle();
    await tester.tap(group(5));
    await tester.pumpAndSettle();
    await tester.tap(row(587));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(row(587), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets("tree animates expansion and collapse without changing the selected group", (
    tester,
  ) async {
    await pumpPage(tester, const Size(1440, 900));
    final toggle = find.byKey(const ValueKey("fit-creation-tree-toggle-market-group-5"));
    double nextGroupY() => tester.getTopLeft(group(6)).dy;
    final closed = nextGroupY();
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    final opening = nextGroupY();
    await tester.pumpAndSettle();
    final opened = nextGroupY();
    expect(opening, greaterThan(closed));
    expect(opening, lessThan(opened));
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(nextGroupY(), inExclusiveRange(closed, opened));
    await tester.pumpAndSettle();
    expect(group(7), findsNothing);
    expect(row(597), findsOneWidget);
    expect(nextGroupY(), closed);
  });

  testWidgets("tree scopes include descendant ships and honor the display setting", (tester) async {
    await pumpPage(tester, const Size(1280, 800));
    expect(group(5), findsOneWidget);
    expect(group(6), findsOneWidget);
    expect(group(7), findsNothing);
    for (final id in [587, 597, 608, 609]) {
      expect(row(id), findsOneWidget);
    }
    expect(find.byType(ConsolePanel), findsNothing);
    await tester.tap(group(5));
    await tester.pumpAndSettle();
    expect(group(7), findsOneWidget);
    expect(row(587), findsOneWidget);
    expect(row(609), findsOneWidget);
    expect(row(608), findsNothing);
    await tester.tap(find.byTooltip("Collapse all"));
    await tester.pumpAndSettle();
    expect(group(7), findsNothing);
    expect(row(609), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("fit-creation-tree-toggle-market-group-5")));
    await tester.pumpAndSettle();
    await tester.tap(group(7));
    await tester.pumpAndSettle();
    expect(row(587), findsNothing);
    expect(row(609), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeFitCreationPage)),
      listen: false,
    );
    void select(TypeListDisplayVariant variant) => container
        .read(appSettingServiceProvider.notifier)
        .update((setting) => setting.copyWith(shipSelectListDisplayVariant: variant));

    select(TypeListDisplayVariant.category);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("fit-creation-tree-group-25")), findsOneWidget);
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

  testWidgets("compact drills down while desktop keeps naming beside the list", (tester) async {
    for (final size in [const Size(390, 844), const Size(1440, 900)]) {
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
      final wide = size.width >= 900;
      final scope = wide ? group(5) : find.byType(MarketGroupListTile).first;
      final rifter = wide
          ? find.byKey(const ValueKey("fit-creation-type-587"))
          : find.byType(TypeListTile);
      await tester.tap(scope);
      await tester.pumpAndSettle();
      expect(rifter, findsOneWidget);
      expect(find.text("Rifter"), findsOneWidget);

      await tester.tap(rifter);
      await tester.pumpAndSettle();
      if (wide) {
        expect(router.current.name, FitCreationRoute.name);
        expect(find.byType(DesktopNavigation), findsOneWidget);
        expect(find.text("Rifter"), findsNWidgets(2));
        expect(find.byType(TextFormField), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        continue;
      }
      expect(router.current.name, FitCreationDetailsRoute.name);
      expect(find.byType(MultipurposeFitCreationDetailsPage), findsOneWidget);
      expect(find.byType(TextFormField), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(router.current.name, FitCreationRoute.name);
      expect(rifter, findsOneWidget);
      expect(find.text("Rifter"), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets("details route restores the ship from a direct link", (tester) async {
    final router = AppRouter();
    addTearDown(router.dispose);
    router.routeInfoProvider(
      initialRouteInformation: RouteInformation(uri: Uri.parse("/workspace/create-fit/587")),
    );
    await pumpPage(
      tester,
      const Size(390, 844),
      router: router,
      fitRegistry: FitRegistry(fits: IMap()),
    );

    expect(router.current.name, FitCreationDetailsRoute.name);
    expect(find.byType(MultipurposeFitCreationDetailsPage), findsOneWidget);
    expect(find.text("Rifter"), findsOneWidget);
    expect(tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text, "New Fit 1");
    await tester.enterText(find.byType(TextFormField), "Linked draft");
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(find.byType(DesktopNavigation), findsOneWidget);
    expect(tester.widget<ListTile>(row(587)).selected, isTrue);
    expect(row(597), findsNothing);
    expect(find.text("Linked draft"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("unavailable desktop links never create a fit on a different hull", (tester) async {
    await pumpPage(
      tester,
      const Size(1440, 900),
      home: const MultipurposeFitCreationDetailsPage(shipId: 999),
    );
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(row(587));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
  });

  testWidgets("compact drilldown keeps the selected sidebar branch visible on wide", (
    tester,
  ) async {
    await pumpPage(tester, const Size(390, 844));
    await tester.tap(find.byType(MarketGroupListTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MarketGroupListTile));
    await tester.pumpAndSettle();
    expect(find.text("Maller"), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("fit-creation-tree-market-group-7")), findsOneWidget);
    expect(row(609), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("fit search, empty state, sorting and drafts survive a narrow split", (tester) async {
    const fit = FitMetadata(
      fitId: "saved",
      shipTypeId: 587,
      name: "Patrol",
      lastModified: 0,
      description: "",
      checkoutRef: CheckoutRef(checkoutId: "test", serverId: "test"),
    );
    await pumpPage(
      tester,
      const Size(1440, 900),
      fitRegistry: FitRegistry(fits: IMap(const {"saved": fit})),
    );
    await tester.tap(row(587));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), "Draft");
    await tester.tap(row(597));
    await tester.pumpAndSettle();
    expect(find.text("Draft"), findsNothing);
    await tester.tap(row(587));
    await tester.pumpAndSettle();
    expect(row(597), findsOneWidget);
    expect(find.text("Draft"), findsOneWidget);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    final loc = lookupAppLocalizations(const Locale("en"));
    expect(find.text(loc.copy), findsOneWidget);
    expect(find.text(loc.fitListActionExport), findsOneWidget);
    expect(find.text(loc.fitListActionShare), findsNothing);
    await tester.tap(find.text(loc.delete));
    await tester.pumpAndSettle();
    expect(find.text(loc.fitCreationPageDialogDeleteFitTitle), findsOneWidget);
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    await tester.enterText(getSearch(), "patrol");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("fit-creation-search-type-587")), findsOneWidget);
    await tester.enterText(getSearch(), "absent");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text(loc.typeSearchNoResults), findsOneWidget);
    await tester.tap(find.byTooltip(loc.typeSearchClear));
    await tester.pumpAndSettle();
    expect(row(597), findsOneWidget);
    await tester.tap(row(587));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.sort));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row(587)).dy, lessThan(tester.getTopLeft(row(608)).dy));
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    expect(find.text("Draft"), findsOneWidget);
    await tester.tap(find.byTooltip("Ship groups"));
    await tester.pumpAndSettle();
    await tester.tap(group(5));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(row(597), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("wide search and compact reflow preserve query, scope, and details navigation", (
    tester,
  ) async {
    final router = AppRouter();
    addTearDown(router.dispose);
    router.routeInfoProvider(
      initialRouteInformation: RouteInformation(uri: Uri.parse("/workspace/create-fit")),
    );
    await pumpPage(
      tester,
      const Size(1280, 800),
      router: router,
      fitRegistry: FitRegistry(fits: IMap()),
    );
    if (group(5).evaluate().isEmpty) {
      await tester.tap(find.byTooltip("Ship groups"));
      await tester.pumpAndSettle();
    }
    await tester.tap(group(5));
    await tester.pumpAndSettle();
    await tester.enterText(getSearch(), "Rifter");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("fit-creation-search-type-587")), findsOneWidget);
    expect(find.text("Maller"), findsNothing);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(getSearch()).controller?.text, "Rifter");
    expect(find.byType(TypeListTile), findsOneWidget);
    expect(
      find.descendant(of: find.byType(TypeListTile), matching: find.text("Rifter")),
      findsOneWidget,
    );
    await tester.tap(find.byType(TypeListTile));
    await tester.pumpAndSettle();
    expect(router.current.name, FitCreationDetailsRoute.name);
    await tester.pageBack();
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(getSearch()).controller?.text, "Rifter");
    expect(find.byKey(const ValueKey("fit-creation-search-type-587")), findsOneWidget);

    await tester.tap(find.byTooltip("Clear search"));
    await tester.pumpAndSettle();
    expect(row(587), findsOneWidget);
    expect(row(609), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("legacy creation keeps its original full-width selector", (tester) async {
    await pumpPage(tester, const Size(1280, 800), home: const LegacyFitCreationPage());
    expect(find.byKey(const ValueKey("fit-creation-sidebar")), findsNothing);
    expect(find.byType(ConsolePanel), findsNothing);
    expect(find.byType(MarketGroupListTile), findsNWidgets(2));
    expect(find.byType(TypeListTile), findsOneWidget);
    expect(tester.takeException(), isNull);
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
      fitRegistry: FitRegistry(fits: IMap(const {"existing": existing})),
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
    expect(find.byType(DesktopPane), findsOneWidget);
    expect(find.text("Related fits"), findsOneWidget);
    expect(row(587), findsOneWidget);
    expect(tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets("suggested fit name skips existing names for the ship", (tester) async {
    const existing = FitMetadata(
      fitId: "existing",
      shipTypeId: 587,
      name: "New Fit 2",
      lastModified: 0,
      description: "",
      checkoutRef: CheckoutRef(checkoutId: "test", serverId: "test"),
    );
    await pumpPage(
      tester,
      const Size(390, 844),
      home: const MultipurposeFitCreationDetailsPage(shipId: 587),
      fitRegistry: FitRegistry(fits: IMap(const {"existing": existing})),
    );

    expect(tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text, "New Fit 3");
    expect(tester.takeException(), isNull);
  });

  testWidgets("creation locks navigation and reports storage failures inline", (tester) async {
    final fitManager = _PendingFitManager();
    await pumpPage(
      tester,
      const Size(390, 844),
      home: const MultipurposeFitCreationDetailsPage(shipId: 587),
      fitRegistry: FitRegistry(fits: IMap()),
      fitManager: fitManager,
    );

    await tester.tap(find.text("Create Fit"));
    await tester.pump();
    TextButton openInPlatformButton() =>
        tester.widget<TextButton>(find.widgetWithText(TextButton, "Open in Platform"));
    expect(openInPlatformButton().onPressed, isNull);

    fitManager.pendingNewFit.completeError(StateError("storage unavailable"));
    await tester.pumpAndSettle();

    expect(openInPlatformButton().onPressed, isNotNull);
    expect(find.text(formatInlineError(Errors.fitCreateFailed())), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
