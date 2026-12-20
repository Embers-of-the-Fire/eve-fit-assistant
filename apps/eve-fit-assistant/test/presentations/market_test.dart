@TestOn("vm")
library;

import "dart:io";

import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/groups.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:efa_proto/utils.pb.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/market_price/models/fit_price.dart";
import "package:eve_fit_assistant/features/market_price/models/market_order.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_order_service.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/orders_page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/market/page.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

const _names = {5001: "Rifter", 5002: "Frigate", 5003: "Ships", 5004: "Frigates"};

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

void main() {
  late Directory temp;
  late RepoCollectionService collection;
  late bool collectionAvailable;
  late LocalizationDbService localization;
  late MarketBook book;
  var orderLoads = 0;

  setUp(() async {
    collectionAvailable = true;
    temp = Directory.systemTemp.createTempSync("efa_market_preview_");
    PathProvider.appSupportPath = temp.path;
    await AppSettingService.init();
    final data = Collection()
      ..marketGroups[5] = MarketGroup(
        marketGroupId: 5,
        marketGroupName: LocalizationID(id: 5003),
        groups: [6],
      )
      ..marketGroups[6] = MarketGroup(
        marketGroupId: 6,
        parentGroupId: 5,
        marketGroupName: LocalizationID(id: 5004),
        types: [587],
      )
      ..groups[42] = Group(groupId: 42, groupName: LocalizationID(id: 5002))
      ..types[587] = pb.Type(
        typeId: 587,
        typeName: LocalizationID(id: 5001),
        groupId: 42,
        marketGroupId: 6,
        published: true,
      );
    collection = RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer());
    MarketOrder order({required bool buy}) => MarketOrder.fromJson({
      "order_id": buy ? 2 : 1,
      "type_id": 587,
      "price": buy ? 10.25 : 12.34,
      "volume_remain": 5,
      "min_volume": 1,
      "issued": DateTime.now().toUtc().toIso8601String(),
      "duration": 30,
      "location_id": 60003760,
      "system_id": 30000142,
      "range": "station",
      "is_buy_order": buy,
    });
    book = MarketBook([order(buy: false), order(buy: true)], stale: false);
    localization = _FakeLocalizationDbService();
    orderLoads = 0;
  });

  tearDown(() async {
    await localization.close();
    await temp.delete(recursive: true);
  });

  Future<void> pumpMarket(WidgetTester tester, Size size, {double textScale = 1}) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repoCollectionProvider.overrideWith((_) => collectionAvailable ? collection : null),
          localizationDbServiceProvider.overrideWith((_) async => localization),
          dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
          marketPriceServerProvider.overrideWith((_) async => MarketServer.tranquility),
          marketQuoteProvider(
            587,
          ).overrideWith((_) async => const TypePriceEstimate(sell: 12.34, buy: 10.25)),
          marketOrdersProvider(587).overrideWith((_) async {
            orderLoads++;
            return book;
          }),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale("en"),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const MultipurposeMarketCenterPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openOrders(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey("market-detail-group-5")));
    await tester.pumpAndSettle();
    expect(find.byType(TypeNameText), findsOneWidget);
    await tester.tap(find.byType(TypeNameText));
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeMarketOrderPage), findsOneWidget);
  }

  testWidgets("wide market uses quote columns and refreshable order panels", (tester) async {
    await pumpMarket(tester, const Size(1280, 900));
    expect(find.byKey(const ValueKey("market-sidebar")), findsOneWidget);
    expect(find.byKey(const ValueKey("market-detail-panel")), findsOneWidget);
    expect(find.byKey(const ValueKey("market-tree-group-6")), findsNothing);
    await tester.tap(find.byKey(const ValueKey("market-tree-toggle-5")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-tree-group-6")), findsOneWidget);
    expect(find.byKey(const ValueKey("market-detail-group-6")), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("market-tree-toggle-5")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-tree-group-6")), findsNothing);
    expect(find.byKey(const ValueKey("market-detail-group-6")), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("market-tree-group-5")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-detail-group-6")), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("market-detail-group-6")));
    await tester.pumpAndSettle();
    expect(find.text("LOWEST SELL"), findsOneWidget);
    expect(find.text("HIGHEST BUY"), findsOneWidget);
    expect(find.text("12.34 ISK"), findsOneWidget);
    expect(find.text("10.25 ISK"), findsOneWidget);
    await tester.tap(find.byType(TypeNameText));
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeMarketOrderPage), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(find.text("PRICE"), findsNWidgets(2));
    expect(find.text("QUANTITY"), findsNWidgets(2));
    expect(orderLoads, 1);
    await tester.tap(find.text("Refresh orders"));
    await tester.pumpAndSettle();
    expect(orderLoads, 2);
  });

  testWidgets("external search finds and opens a marketable type", (tester) async {
    expect(await localization.searchNames("Rifter", "en", limit: null), {5001: "Rifter"});
    expect(collection.getTypeIdByNameId(5001), 587);
    await pumpMarket(tester, const Size(390, 844));
    await tester.enterText(find.byType(TextField), "Rifter");
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.byType(TypeNameText), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "Rifter");
    expect(find.byIcon(Icons.clear), findsOneWidget);
    expect(find.byType(TypeNameText), findsOneWidget);
    expect(
      find.descendant(of: find.byType(TypeNameText), matching: find.text("Rifter")),
      findsOneWidget,
    );
    await tester.tap(find.byType(TypeNameText));
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeMarketOrderPage), findsOneWidget);
  });

  testWidgets("pending market search resumes after collection reload", (tester) async {
    await pumpMarket(tester, const Size(390, 844));
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(MultipurposeMarketCenterPage)),
      listen: false,
    );
    await tester.enterText(find.byType(TextField), "Rifter");
    collectionAvailable = false;
    scope.invalidate(repoCollectionProvider);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    collectionAvailable = true;
    scope.invalidate(repoCollectionProvider);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, "Rifter");
    expect(find.byKey(const ValueKey("market-type-587")), findsOneWidget);
  });

  testWidgets("compact market opens tabbed order books", (tester) async {
    await pumpMarket(tester, const Size(390, 844));
    await openOrders(tester);
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text("Tranquility · The Forge · ESI"), findsOneWidget);
    expect(find.textContaining("Range:"), findsNothing);
    await tester.tap(find.text("Buy orders"));
    await tester.pumpAndSettle();
    expect(find.textContaining("Range: Station"), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.textContaining("Range: Station"), findsOneWidget);
  });

  testWidgets("removing the current market group releases system back", (tester) async {
    await pumpMarket(tester, const Size(390, 844));
    await tester.tap(find.byKey(const ValueKey("market-detail-group-5")));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(MultipurposeMarketCenterPage));
    final route = ModalRoute.of(context)!;
    expect(route.popDisposition, RoutePopDisposition.doNotPop);
    collection = RepoCollectionService.decodeFromBytes(
      collectionBytes: Collection().writeToBuffer(),
    );
    ProviderScope.containerOf(context, listen: false).invalidate(repoCollectionProvider);
    await tester.pumpAndSettle();
    expect(route.popDisposition, RoutePopDisposition.bubble);
  });

  testWidgets("market group selection survives compact and wide resizing", (tester) async {
    await pumpMarket(tester, const Size(1280, 900));
    await tester.tap(find.byKey(const ValueKey("market-tree-group-5")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-detail-group-6")), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-sidebar")), findsNothing);
    expect(find.byKey(const ValueKey("market-detail-group-6")), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey("market-detail-group-6")));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-type-587")), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("market-sidebar")), findsOneWidget);
    expect(find.byKey(const ValueKey("market-tree-group-6")), findsOneWidget);
    expect(find.byKey(const ValueKey("market-type-587")), findsOneWidget);
  });

  testWidgets("large text collapses wide quote and summary columns", (tester) async {
    await pumpMarket(tester, const Size(900, 800), textScale: 1.3);
    await tester.tap(find.byKey(const ValueKey("market-detail-group-5")));
    await tester.pumpAndSettle();
    expect(find.text("LOWEST SELL"), findsNothing);
    expect(find.textContaining("12.34 ISK"), findsOneWidget);
    await tester.tap(find.byType(TypeNameText));
    await tester.pumpAndSettle();
    expect(find.byType(MultipurposeMarketOrderPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
