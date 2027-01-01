@TestOn("vm")
library;

import "package:efa_proto/collections.pb.dart";
import "package:efa_proto/market_groups.pb.dart";
import "package:efa_proto/types.pb.dart" as pb;
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/market_price/models/fit_price.dart";
import "package:eve_fit_assistant/features/market_price/models/market_server.dart";
import "package:eve_fit_assistant/features/market_price/state/market_price_service.dart";
import "package:eve_fit_assistant/features/starmap/data.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/catalog.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/desktop_page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/workspace/target_view.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/workspace/manager.dart";
import "package:eve_fit_assistant/storage/workspace/models.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

import "../storage/fs/memory_doc_store.dart";

void main() {
  late MemoryDocStore store;
  late ProviderContainer container;
  late List<(WorkspaceTarget, String, String?)> opened;

  setUp(() {
    store = MemoryDocStore();
    container = ProviderContainer.test(
      overrides: [workspaceStoreProvider.overrideWithValue(store)],
    );
    opened = [];
  });

  tearDown(() => container.dispose());

  Future<void> seed() async {
    final manager = container.read(workspaceManagerProvider.notifier);
    await manager.ready;
    await manager.recordOpen(
      const WorkspaceToolTarget(WorkspaceArea.market),
      title: "Market Center",
      subtitle: "Compare prices and market orders",
    );
    await manager.recordOpen(const WorkspaceItemTarget(587), title: "Rifter");
    await manager.recordOpen(const WorkspaceItemTarget(999), title: "Old item");
    await manager.synced;
  }

  WorkspaceGroups tools() => {
    "Ships & pilots": [
      WorkspaceEntry(
        "Fitting",
        Icons.precision_manufacturing_outlined,
        () {},
        hint: "Manage ship fits and characters",
        tool: WorkspaceTool.fitting,
      ),
    ],
    "Production & trade": [
      WorkspaceEntry(
        "Market Center",
        Icons.storefront_outlined,
        () {},
        hint: "Compare prices and market orders",
        tool: WorkspaceTool.market,
      ),
    ],
    "New Eden": [
      WorkspaceEntry(
        "Item Database",
        Icons.inventory_2_outlined,
        () {},
        hint: "Look up ships, modules and attributes.",
        tool: WorkspaceTool.items,
      ),
    ],
  };

  Future<void> pump(WidgetTester tester, {bool seedData = true}) async {
    if (seedData) await seed();
    final data = Collection()
      ..marketGroups[6] = MarketGroup(marketGroupId: 6, types: [587])
      ..types[587] = pb.Type(typeId: 587, marketGroupId: 6, published: true);
    final overrides = [
      workspaceStoreProvider.overrideWithValue(store),
      marketPriceServerProvider.overrideWith((_) async => MarketServer.serenity),
      hasStarMapProvider.overrideWithValue(false),
      repoCollectionProvider.overrideWithValue(
        RepoCollectionService.decodeFromBytes(collectionBytes: data.writeToBuffer()),
      ),
      localizationDbServiceProvider.overrideWith((_) async => null),
      marketQuoteProvider(587).overrideWith((_) async => const TypePriceEstimate(sell: 123.45)),
    ];
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale("en"),
            home: Scaffold(
              body: MultipurposeDesktopWorkspacePage(
                tools: tools(),
                onOpen: (target, title, subtitle) => opened.add((target, title, subtitle)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("activity search, filters and unavailable cleanup stay in sync", (tester) async {
    await pump(tester);
    expect(find.text("Recent activity"), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is Text && widget.data == "Rifter"),
      findsOneWidget,
    );
    expect(find.text("Old item"), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("workspace-activity-item:587")));
    await tester.pumpAndSettle();
    expect(opened.single.$1.key, "item:587");
    expect(opened.single.$2, "Rifter");

    await tester.enterText(find.byType(TextField), "Rifter");
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((widget) => widget is Text && widget.data == "Rifter"),
      findsOneWidget,
    );
    expect(find.text("Old item"), findsNothing);
    expect(find.text("Market Center"), findsNothing);
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<WorkspaceArea?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Item Database").last);
    await tester.pumpAndSettle();
    expect(find.text("Market Center"), findsNothing);
    await tester.tap(find.byTooltip("Remove from recent activity"));
    await tester.pumpAndSettle();
    expect(find.text("Old item"), findsNothing);
    expect(
      container
          .read(workspaceManagerProvider)
          .activities
          .any((entry) => entry.target.key == "item:999"),
      isFalse,
    );

    await tester.enterText(find.byType(TextField), "no matching target");
    await tester.pumpAndSettle();
    await tester.tap(find.text("Reset filters"));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    expect(find.text("Market Center"), findsOneWidget);
  });

  testWidgets("first visit exposes available tools and compact-style tool search", (tester) async {
    await pump(tester, seedData: false);
    expect(find.text("Fitting"), findsOneWidget);
    expect(find.text("Market Center"), findsOneWidget);
    expect(find.text("Item Database"), findsOneWidget);
    expect(find.text("Recent activity"), findsNothing);

    await tester.enterText(find.byType(TextField), "market");
    await tester.pumpAndSettle();
    expect(find.text("Market Center"), findsOneWidget);
    expect(find.text("Fitting"), findsNothing);
    expect(find.text("Item Database"), findsNothing);
  });
}
