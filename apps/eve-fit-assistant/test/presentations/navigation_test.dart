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
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/market/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/workspace/data_update_banner.dart";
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
          home: MarketCenterPage(),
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
    final entry = find.text("View market orders");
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
    expect(find.text("View market orders"), findsOneWidget);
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
        unreadAnnouncementCountProvider.overrideWithValue(0),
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
    select(AppPresentation.multipurpose);
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 0);
    expect(bar().items.map((item) => item.label), [
      loc.frontPageTitleWorkspace,
      loc.frontPageTitleSetting,
    ]);
    expect(find.byType(FloatingActionButton), findsNothing);
    await tester.tap(find.byIcon(Icons.hub_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, StarMapRoute.name);
    expect(find.widgetWithText(AppBar, loc.starMap), findsOneWidget);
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
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, MarketCenterRoute.name);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.precision_manufacturing_outlined));
    await tester.pumpAndSettle();
    expect(router.current.name, FittingWorkspaceRoute.name);
    expect(find.byType(FitListPage), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(router.current.name, FrontRoute.name);
    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.text(loc.settingTileAppSettingsTitle), findsOneWidget);
    select(AppPresentation.legacy);
    await tester.pumpAndSettle();
    expect(bar().selectedIndex, 0);
    expect(find.byType(DataUpdateBanner), findsOneWidget);
  });
}
