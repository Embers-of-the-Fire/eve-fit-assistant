@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:efa_universe/efa_universe.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/features/market_price/models/fit_price.dart";
import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/market_price/ui/market_order_page.dart";
import "package:eve_fit_assistant/features/starmap/data.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/workspace/data_update_banner.dart";
import "package:eve_fit_assistant/presentations/legacy/market/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/desktop.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/starmap/chart.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/storage/character/manager.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/repo/batch_data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart" show None;

void main() {
  late Directory temp;
  setUp(() async {
    temp = Directory.systemTemp.createTempSync("efa_navigation_");
    PathProvider.appSupportPath = temp.path;
    await AppSettingService.init();
  });
  tearDown(() => temp.deleteSync(recursive: true));

  testWidgets("all eight rail destinations fit, align and animate around one icon column", (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1280, 600);
    addTearDown(tester.view.reset);
    void open() {}
    final destinations = [
      WorkspaceEntry("Workspace", Icons.dashboard_rounded, open),
      for (final tool in WorkspaceTool.values)
        WorkspaceEntry(tool.name, Icons.build_outlined, open, tool: tool),
      WorkspaceEntry("Community", Icons.groups_rounded, open, count: 1),
      WorkspaceEntry("Settings", Icons.settings_rounded, open),
    ];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale("en"),
          home: Row(children: [DesktopNavigation(destinations: destinations, selected: 7)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rail = find.byType(DesktopNavigation);
    final menu = find.byIcon(Icons.menu_rounded);
    final icons = find.descendant(of: rail, matching: find.byType(Icon));
    final entries = find.descendant(of: rail, matching: find.byType(InkWell));
    void checkLayout() {
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scroll.position.maxScrollExtent, 0);
      expect(
        tester.getRect(rail).bottom - tester.getRect(find.text("Settings")).bottom,
        greaterThanOrEqualTo(20),
      );
      expect(icons, findsNWidgets(9));
      for (var i = 0; i < 9; i++) {
        expect(tester.getCenter(icons.at(i)).dx, closeTo(46, .01));
      }
      final settings = tester.getRect(entries.last);
      final community = tester.getRect(entries.at(entries.evaluate().length - 2));
      expect(settings.top - community.bottom, closeTo(12, .01));
    }

    checkLayout();
    expect(find.text("EFA"), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    final expandedWidth = tester.getSize(rail).width;
    await tester.tap(menu);
    await tester.pump();
    await tester.pump(kThemeAnimationDuration ~/ 2);
    expect(tester.getSize(rail).width, inExclusiveRange(92, expandedWidth));
    expect(tester.getCenter(menu).dx, tester.getCenter(find.byIcon(Icons.settings_rounded)).dx);
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width, 92);
    expect(find.text("EFA"), findsNothing);
    checkLayout();

    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    await tester.tap(menu);
    await tester.pump();
    expect(tester.getSize(rail).width, expandedWidth);
    checkLayout();
  });

  testWidgets("desktop links, scoped search and Back survive changes in window size", (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);
    final router = AppRouter();
    addTearDown(router.dispose);
    router.routeInfoProvider(
      initialRouteInformation: RouteInformation(uri: Uri.parse("/?tool=items")),
    );
    final data = Collection()
      ..marketGroups[5] = MarketGroup(marketGroupId: 5, groups: [6])
      ..marketGroups[6] = MarketGroup(marketGroupId: 6, parentGroupId: 5, types: [587])
      ..types[587] = pb.Type(typeId: 587, marketGroupId: 6, published: true);
    final container = ProviderContainer.test(
      overrides: [
        availableAppReleaseProvider.overrideWith((_) async => const None()),
        batchDataUpdateControllerProvider.overrideWithValue(const BatchDataUpdateStatus.unknown()),
        unreadAnnouncementCountProvider.overrideWithValue(0),
        hasStarMapProvider.overrideWithValue(false),
        marketPriceServerProvider.overrideWith((_) async => MarketServer.serenity),
        repoCollectionProvider.overrideWithValue(
          RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer()),
        ),
        localizationDbServiceProvider.overrideWith((_) async => null),
        pendingVersionBumpProvider.overrideWithValue(false),
        dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
        nativeFitEngineServiceProvider.overrideWithValue(
          const NativeFitEngineState.notInitialized(),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: ThemeData.dark(),
          routerConfig: router.config(includePrefixMatches: false),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale("zh"),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final rail = find.byType(DesktopNavigation);
    expect(tester.getSize(rail).width, 92);
    expect(find.byIcon(Icons.hub_outlined), findsNothing);
    final field = find.byType(TextField);
    String query() => tester.widget<TextField>(field).controller!.text;
    expect(tester.getCenter(field).dy, lessThan(80));
    await tester.enterText(field, "Rifter");
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    expect(query(), isEmpty);
    await tester.tap(find.byKey(const ValueKey("market-tree-group-5")));
    await tester.pumpAndSettle();
    final childGroup = find.byKey(const ValueKey("market-detail-group-6"));
    expect(childGroup, findsOneWidget);
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.current.queryParams.optString("tool"), isNull);
    await tester.tap(find.descendant(of: rail, matching: find.byIcon(Icons.storefront_outlined)));
    await tester.pumpAndSettle();
    expect(childGroup, findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.current.queryParams.optString("tool"), "market");
    expect(find.byKey(const ValueKey("market-detail-group-5")), findsOneWidget);
    await tester.enterText(field, "Venture");
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pumpAndSettle();
    expect(query(), "Rifter");
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width, greaterThan(200));
    expect(query(), "Rifter");
    tester.view.physicalSize = const Size(900, 360);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.settings_rounded).hitTestable(), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(rail, findsNothing);
    expect(query(), "Rifter");
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    unawaited(router.pushPath("/types"));
    await tester.pumpAndSettle();
    expect(rail, findsOneWidget);
    expect(router.current.name, TypeDatabaseRoute.name);
    await tester.enterText(field, "Merlin");
    tester.view.physicalSize = const Size(360, 720);
    await tester.pumpAndSettle();
    expect(query(), "Merlin");
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(query(), "Merlin");
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(router.stack.single.name, FrontRoute.name);
    await router.navigate(FrontRoute(tool: "map"));
    await tester.pumpAndSettle();
    expect(tester.widget<DesktopNavigation>(rail).selected, 0);
    expect(find.byType(StarChart), findsNothing);
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pumpAndSettle();
    expect(tester.getSize(field).width, lessThanOrEqualTo(540));
    expect(tester.takeException(), isNull);
  });

  testWidgets("bottom destinations retain their height with a home indicator", (tester) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..viewPadding = const FakeViewPadding(bottom: 34);
    for (final keyboard in [false, true]) {
      tester.view
        ..padding = FakeViewPadding(bottom: keyboard ? 0 : 34)
        ..viewInsets = FakeViewPadding(bottom: keyboard ? 300 : 0);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNavigationBar(
              items: const [
                NavigationDestination(icon: Icon(Icons.home), label: "Home"),
                NavigationDestination(icon: Icon(Icons.settings), label: "Settings"),
              ],
              selectedIndex: 0,
              onSelect: (_) {},
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(BottomAppBar)).height, keyboard ? 64 : 98);
      expect(MediaQuery.viewPaddingOf(tester.element(find.byType(BottomNavigationBar))).bottom, 0);
    }
  });

  testWidgets("market tree and long-press detail open orders only on request", (tester) async {
    final data = Collection()
      ..marketGroups[5] = MarketGroup(marketGroupId: 5, groups: [6])
      ..marketGroups[6] = MarketGroup(marketGroupId: 6, parentGroupId: 5, types: [587])
      ..types[587] = pb.Type(typeId: 587, marketGroupId: 6, published: true);
    final collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    var orderLoads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repoCollectionProvider.overrideWithValue(collection),
          localizationDbServiceProvider.overrideWith((_) async => null),
          dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
          marketPriceServerProvider.overrideWith((_) async => MarketServer.serenity),
          marketQuoteProvider(587).overrideWith((_) async => const TypePriceEstimate(sell: 12.34)),
          marketOrdersProvider(587).overrideWith((_) async {
            orderLoads++;
            if (orderLoads == 1) return MarketBook([], stale: false);
            return MarketBook([
              MarketOrder.fromJson({
                "order_id": 1,
                "type_id": 587,
                "price": 1012.25,
                "volume_remain": 5,
                "min_volume": 1,
                "issued": DateTime.now().toUtc().toIso8601String(),
                "duration": 30,
                "location_id": 60003760,
                "system_id": 30000142,
                "range": "station",
                "is_buy_order": false,
              }),
            ], stale: true);
          }),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale("en"),
          home: LegacyMarketCenterPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MarketGroupListTile));
    await tester.pumpAndSettle();
    expect(find.textContaining("12.34 ISK"), findsOneWidget);
    expect(find.textContaining("Highest buy  —"), findsOneWidget);
    await tester.longPress(find.byType(TypeListTile));
    await tester.pumpAndSettle();
    expect(orderLoads, 0);
    final entry = find.textContaining("12.34 ISK");
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(MarketOrderPage), findsOneWidget);
    expect(find.text("Market Orders"), findsOneWidget);
    expect(find.byType(TypeListTile), findsOneWidget);
    expect(find.text("Lowest sell"), findsOneWidget);
    expect(find.text("Highest buy"), findsOneWidget);
    final caption = find.text("Serenity · The Forge · ESI");
    expect(
      tester.getTopLeft(caption).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(TypeListTile)).dy),
    );
    expect(orderLoads, 1);
    expect(find.text("No orders"), findsWidgets);
    await tester.tap(find.byTooltip("Refresh orders"));
    await tester.pumpAndSettle();
    expect(find.textContaining("30000142"), findsNothing);
    expect(find.textContaining("60003760"), findsNothing);
    expect(find.text("1,012.25 ISK"), findsNWidgets(2));
    expect(find.textContaining("Cached orders"), findsOneWidget);
    await tester.longPress(find.byType(TypeListTile));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp("View market orders")), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MarketOrderPage), findsOneWidget);
  });

  testWidgets("switching layouts resets navigation and isolates fitting access", (tester) async {
    final router = AppRouter();
    addTearDown(router.dispose);
    final container = ProviderContainer.test(
      overrides: [
        availableAppReleaseProvider.overrideWith((_) async => const None()),
        batchDataUpdateControllerProvider.overrideWithValue(const BatchDataUpdateStatus.unknown()),
        unreadAnnouncementCountProvider.overrideWithValue(3),
        hasStarMapProvider.overrideWithValue(true),
        starAtlasProvider.overrideWith(
          (_) async => StarAtlas(
            Universe(
              regions: [Area(id: 10000002, nameId: 1)],
              constellations: [Area(id: 20000020, nameId: 2)],
              systems: [
                StarSystem(
                  id: 30000142,
                  regionId: 10000002,
                  constellationId: 20000020,
                  nameId: 3,
                  security: .945,
                  gates: [Gate(destination: 30000144)],
                ),
                StarSystem(
                  id: 30000144,
                  regionId: 10000002,
                  constellationId: 20000020,
                  nameId: 4,
                  y: 9460000000000000,
                ),
              ],
            ),
            const {1: "The Forge", 2: "Kimotoro", 3: "Jita", 4: "Perimeter"},
            const {},
          ),
        ),
        marketPriceServerProvider.overrideWith((_) async => MarketServer.serenity),
        repoCollectionProvider.overrideWithValue(null),
        pendingVersionBumpProvider.overrideWithValue(false),
        dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
        nativeFitEngineServiceProvider.overrideWithValue(
          const NativeFitEngineState.notInitialized(),
        ),
        fitRegistryManagerProvider.overrideWithValue(FitRegistry(fits: IMap())),
        characterRegistryManagerProvider.overrideWithValue(
          const CharacterRegistry(characters: IMap.empty()),
        ),
      ],
    );
    void select(AppPresentation presentation) => container
        .read(appSettingServiceProvider.notifier)
        .update((setting) => setting.copyWith(presentation: presentation));
    select(AppPresentation.legacy);
    router.routeInfoProvider(
      initialRouteInformation: RouteInformation(uri: Uri.parse("/workspace/fitting")),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router.config(includePrefixMatches: false),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale("en"),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(router.stack.single.name, FrontRoute.name);
    AppBottomNavigationBar bar() => tester.widget(find.byType(AppBottomNavigationBar));
    final loc = AppLocalizations.of(tester.element(find.byType(Scaffold)));
    expect(bar().items.map((item) => item.label), [
      loc.frontPageTitleWorkspace,
      loc.frontPageTitleFitList,
      loc.frontPageTitleCharacter,
      loc.frontPageTitleSetting,
    ]);
    expect(find.byType(DataUpdateBanner), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byIcon(Icons.precision_manufacturing_outlined), findsNothing);
    expect(find.byIcon(Icons.hub_outlined), findsNothing);
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, MarketCenterRoute.name);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(FitImportDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(FitImportDialog))).pop();
    await tester.pumpAndSettle();

    unawaited(router.push(const FittingWorkspaceRoute()));
    await tester.pumpAndSettle();
    expect(router.stack.single.name, FrontRoute.name);

    await tester.tap(find.byIcon(Icons.list_alt_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(FitListPage), findsOneWidget);
    expect(find.text(loc.fitListEmptyTitle), findsOneWidget);
    select(AppPresentation.multipurpose);
    await tester.pumpAndSettle();
    final navigation = tester.widget<BottomNavigationBar>(find.byType(BottomNavigationBar));
    expect(navigation.currentIndex, 0);
    expect(navigation.showUnselectedLabels, isFalse);
    expect(tester.widget<BottomAppBar>(find.byType(BottomAppBar)).shape, isNull);
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.widgetWithText(AppBar, loc.workspaceBrand), findsOneWidget);
    expect(find.text(loc.workspaceShips), findsOneWidget);
    expect(find.widgetWithText(ListTile, loc.frontPageTitleFitting), findsOneWidget);
    expect(navigation.items.map((item) => item.label), [
      loc.workspaceHome,
      loc.workspaceCommunity,
      loc.frontPageTitleSetting,
    ]);
    expect(find.text(loc.workspaceDiscussion), findsNothing);
    expect(find.text(loc.workspaceTabManualTitle), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    final pages = tester.widget<PageView>(find.byType(PageView)).controller!;
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(pages.page, allOf(greaterThan(0), lessThan(2)));
    await tester.pumpAndSettle();
    expect(pages.page, 2);
    expect(find.text(loc.settingTileAppSettingsTitle), findsOneWidget);
    expect(find.text(loc.settingsPreferences), findsNothing);
    await tester.tap(find.byIcon(Icons.dashboard_rounded));
    await tester.pumpAndSettle();
    expect(pages.page, 0);
    await tester.ensureVisible(find.byIcon(Icons.hub_outlined));
    await tester.tap(find.byIcon(Icons.hub_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, StarMapRoute.name);
    expect(find.widgetWithText(AppBar, loc.starMap), findsOneWidget);
    final chart = find.byType(StarChart);
    final scheme = Theme.of(tester.element(chart)).colorScheme;
    final barColor = tester.widget<AppBar>(find.byType(AppBar)).backgroundColor;
    expect(WidgetStateProperty.resolveAs<Color?>(barColor, {}), scheme.surfaceContainerLow);
    for (final control in [find.byTooltip(loc.starMapSearch), find.byType(DropdownButton<int>)]) {
      expect(
        find.ancestor(
          of: control,
          matching: find.byWidgetPredicate(
            (widget) => widget is Material && widget.color == scheme.surfaceContainer,
          ),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(of: chart, matching: find.byType(CustomPaint)),
      paints..rrect(color: scheme.surfaceContainer),
    );
    expect(tester.widget<AppBar>(find.byType(AppBar)).actions, anyOf(isNull, isEmpty));
    final selector = tester.getCenter(find.byType(DropdownButton<int>));
    final search = tester.getCenter(find.byTooltip(loc.starMapSearch));
    expect(selector.dx, lessThan(search.dx));
    expect(selector.dy, greaterThan(search.dy));
    expect(search.dx, tester.getCenter(find.byTooltip(loc.starMapZoomIn)).dx);
    await tester.tap(find.byTooltip(loc.starMapSearch));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), "jita");
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jita"));
    await tester.pumpAndSettle();
    expect(find.textContaining("30000142"), findsOneWidget);
    await tester.tap(find.text(loc.starMapSetOrigin));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Perimeter"));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.starMapSetDestination));
    await tester.pumpAndSettle();
    expect(find.text("Jita → Perimeter"), findsOneWidget);
    expect(find.text("1.000 LY"), findsOneWidget);
    expect(find.text("Gate jumps: 1"), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), "0.9");
    await tester.pumpAndSettle();
    expect(find.text(loc.starMapOutOfRange), findsOneWidget);
    await tester.enterText(find.byType(TextField), "1");
    await tester.pumpAndSettle();
    expect(find.text(loc.starMapInRange), findsOneWidget);
    await tester.tap(find.text(loc.starMapPhysical));
    await tester.pumpAndSettle();
    expect(container.read(appSettingServiceProvider).starMapSchematic, isFalse);
    expect(find.text("Perimeter"), findsOneWidget);
    expect(find.text("1.000 LY"), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(loc.workspaceRecent), findsOneWidget);
    await tester.ensureVisible(find.byIcon(Icons.storefront_outlined));
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, MarketCenterRoute.name);
    expect(find.byType(MultipurposeMarketCenterPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 720);
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    final appBarSurface = find
        .descendant(of: find.byType(AppBar), matching: find.byType(Material))
        .first;
    final colors = Theme.of(tester.element(find.byType(AppBar))).colorScheme;
    final list = find.byType(SingleChildScrollView).first;
    await tester.drag(list, const Offset(0, 500));
    await tester.pumpAndSettle();
    expect(tester.widget<Material>(appBarSurface).color, colors.surfaceContainerLow);
    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.widget<Material>(appBarSurface).color, colors.surfaceContainer);
    await tester.ensureVisible(find.byIcon(Icons.precision_manufacturing_outlined));
    await tester.tap(find.byIcon(Icons.precision_manufacturing_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, FittingWorkspaceRoute.name);
    final fittingBar = tester.widget<AppBar>(find.byType(AppBar));
    expect((fittingBar.title! as Text).data, loc.frontPageTitleFitList);
    expect(find.byType(BottomAppBar), findsOneWidget);
    expect(
      tester.widget<BottomNavigationBar>(find.byType(BottomNavigationBar)).showUnselectedLabels,
      isFalse,
    );
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).floatingActionButtonLocation,
      FloatingActionButtonLocation.centerDocked,
    );
    expect(find.byType(FitListPage), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
    await tester.tap(find.byTooltip(loc.fitImportDialogTitle));
    await tester.pumpAndSettle();
    expect(find.byType(FitImportDialog), findsOneWidget);
    Navigator.of(tester.element(find.byType(FitImportDialog))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.account_circle_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(CharacterPage), findsOneWidget);
    expect(find.widgetWithText(AppBar, loc.frontPageTitleCharacter), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.widgetWithText(AppBar, loc.frontPageTitleFitList), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(router.current.name, FrontRoute.name);
    await tester.tap(find.byIcon(Icons.groups_rounded));
    await tester.pumpAndSettle();
    expect(find.text(loc.workspaceCommunityTitle), findsOneWidget);
    expect(find.text(loc.workspaceDiscussion), findsOneWidget);
    expect(find.text(loc.workspaceTabAnnouncementTitle), findsOneWidget);
    expect(find.widgetWithText(Badge, "3"), findsOneWidget);
    expect(find.text(loc.workspaceTabManualTitle), findsOneWidget);
    expect(find.text(loc.workspaceTabReportTitle), findsOneWidget);
    expect(find.byIcon(Icons.precision_manufacturing_outlined).hitTestable(), findsNothing);
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, loc.frontPageTitleSetting), findsOneWidget);
    expect(find.text(loc.appSettingsPageSectionGeneral), findsOneWidget);
    await tester.tap(find.byIcon(Icons.groups_rounded));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsNothing);
    expect(find.text(loc.workspaceCommunityTitle), findsOneWidget);
    final rail = find.byType(DesktopNavigation);
    final railState = tester.element(rail);
    Future<void> switchTo(IconData icon) async {
      final entry = find.descendant(of: rail, matching: find.byIcon(icon));
      await tester.ensureVisible(entry);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(tester.element(rail), same(railState));
      expect(router.stack.single.name, FrontRoute.name);
      expect(find.byType(DesktopPane), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
    }

    await switchTo(Icons.storefront_outlined);
    expect(router.current.queryParams.optString("tool"), "market");
    expect(find.byType(MultipurposeMarketCenterPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await switchTo(Icons.dashboard_rounded);
    expect(find.text(loc.workspaceRecentActivity), findsOneWidget);
    await tester.enterText(find.byType(TextField), "fitting");
    await tester.pumpAndSettle();
    expect(find.text(loc.workspaceNoMatchingActivity), findsOneWidget);
    expect(find.text(loc.workspaceMarketHint), findsNothing);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    await switchTo(Icons.precision_manufacturing_outlined);
    expect(find.byType(FitListPage), findsOneWidget);
    expect(find.text(loc.characterBuiltInProfiles), findsOneWidget);
    expect(find.text(loc.fitListEmptyTitle), findsOneWidget);
    expect(find.text(loc.workspaceTabActionCreateFitName), findsOneWidget);
    expect(find.byIcon(Icons.file_download_outlined), findsOneWidget);
    final fitPanel = tester.getRect(find.byType(FitListPage));
    final characterPanel = tester.getRect(find.byType(CharacterPage));
    expect(fitPanel.left, greaterThan(tester.getRect(rail).right));
    expect(fitPanel.width, greaterThan(characterPanel.width));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    await tester.enterText(find.byType(TextField), "fitting");
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("workspace-activity-tool:fitting")));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "fitting");
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.text(loc.workspaceMarketHint), findsOneWidget);
    await switchTo(Icons.hub_outlined);
    await tester.enterText(find.byType(TextField), "jit");
    await tester.pumpAndSettle();
    await tester.tap(find.text("Jita"));
    await tester.pumpAndSettle();
    expect(find.textContaining("30000142"), findsOneWidget);
    await switchTo(Icons.dashboard_rounded);
    unawaited(
      showDialog<void>(
        context: tester.element(rail),
        builder: (_) => const AlertDialog(content: Text("Modal")),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.slash);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
    await switchTo(Icons.hub_outlined);
    expect(find.textContaining("30000142"), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, "Jita");
    await tester.tap(find.byTooltip(loc.desktopCollapseNavigation));
    await tester.pumpAndSettle();
    expect(tester.getSize(rail).width, 92);
    await switchTo(Icons.settings_rounded);
    expect(tester.getSize(rail).width, 92);
    expect(find.text(loc.settingsPreviewName), findsOneWidget);
    expect(
      tester.getCenter(find.text(loc.settingsPreferences)).dx,
      lessThan(tester.getCenter(find.text(loc.settingsTextSize)).dx),
    );
    expect(find.text(loc.settingsColumns), findsNothing);
    await tester.tap(find.text(loc.appSettingsPageFontScaleXL));
    await tester.pumpAndSettle();
    expect(container.read(appSettingServiceProvider).fontScale, 1.5);
    await tester.tap(find.text(loc.appSettingsPageFontScaleM));
    await tester.enterText(find.byType(TextField), loc.settingsColumns);
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text(loc.settingsColumns), findsOneWidget);
    await tester.tap(find.text(loc.settingsData));
    await tester.pumpAndSettle();
    expect(find.text(loc.settingsFrequency), findsOneWidget);
    expect(router.current.queryParams.optString("tool"), "settings");
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text(loc.checkoutImpactDisableConfirmTitle), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(container.read(appSettingServiceProvider).showCheckoutImpactWarnings, isTrue);
    await switchTo(Icons.hub_outlined);
    expect(find.textContaining("30000142"), findsOneWidget);
    select(AppPresentation.legacy);
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 0);
    expect(find.byType(DataUpdateBanner), findsOneWidget);
  });
}
