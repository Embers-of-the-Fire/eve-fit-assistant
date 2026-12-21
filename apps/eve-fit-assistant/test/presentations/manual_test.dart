import "package:auto_route/auto_route.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/manual/manual.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/browser_page.dart";
import "package:eve_fit_assistant/presentations/legacy/manual/search_sheet.dart";
import "package:eve_fit_assistant/presentations/multipurpose/manual/content.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

class _Settings extends AppSettingService {
  _Settings(this.mode);
  final AppPresentation mode;
  @override
  AppSetting build() => AppSetting.fromJson({"locale": "en", "presentation": mode.name});
}

const _root = ManualFolderEntry(
  id: "",
  order: 0,
  names: {},
  descriptions: {},
  docs: [],
  folders: [
    ManualFolderEntry(
      id: "fitting",
      order: 0,
      names: {"en": "Fitting", "zh": "配装"},
      descriptions: {
        "en":
            "Learn how to fit modules, manage your drones, inspect ship statistics and validate a fit before flying.",
      },
      folders: [
        ManualFolderEntry(
          id: "fitting/advanced",
          order: 1,
          names: {"en": "Advanced"},
          descriptions: {},
          folders: [],
          docs: [],
        ),
      ],
      docs: [
        ManualDocEntry(
          id: "fitting/modules",
          order: 0,
          localizations: {
            "en": ManualDocLocalization(
              title: "Modules and Slots",
              summary: "Slot types",
              contentFile: "slots",
            ),
          },
        ),
      ],
    ),
    ManualFolderEntry(
      id: "reference",
      order: 1,
      names: {"en": "Reference", "zh": "参考"},
      descriptions: {},
      folders: [],
      docs: [],
    ),
  ],
);

class _Search extends Fake implements ManualSearchService {
  @override
  Future<List<ManualSearchResult>> search(String query, String localeCode) async => [
    if (query == "slot")
      const ManualSearchResult(
        docId: "fitting/modules",
        title: "Modules and Slots",
        titleRanges: [(start: 12, end: 16)],
        snippet: SearchSnippet(text: "High slots", ranges: []),
      ),
  ];
}

Future<void> _pump(
  WidgetTester tester, {
  AppPresentation mode = AppPresentation.multipurpose,
  double width = 360,
  String language = "en",
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
  final router = AppRouter();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingServiceProvider.overrideWith(() => _Settings(mode)),
        manualTreeProvider.overrideWith((ref) async => _root),
        manualContentProvider(
          "slots",
        ).overrideWith((ref) async => "# Modules and Slots\n\nHigh slot weapons"),
        manualSearchServiceProvider.overrideWith((ref) async => _Search()),
      ],
      child: MaterialApp.router(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        routerConfig: router.config(deepLinkBuilder: (_) => const DeepLink([ManualBrowserRoute()])),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("Legacy manual retains its grid and search sheet", (tester) async {
    await _pump(tester, mode: AppPresentation.legacy, width: 1200);
    expect(find.byType(LegacyManualBrowserPage), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(find.byType(ManualSearchSheet), findsOneWidget);
  });
  testWidgets("Wide manual sizes its content from the space beside the drawer", (tester) async {
    await _pump(tester, width: 900);
    final heading = find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == "User Manual" && widget.style?.fontSize == 28,
    );
    expect(heading, findsOneWidget);
    expect(tester.getSize(find.byType(ManualDirectory)).width, closeTo(616.5, .01));
    expect(
      tester.getCenter(find.byType(TextField)).dy,
      tester.getCenter(heading).dy,
      reason: "Search stays beside the heading when the available content width permits it",
    );
  });
  testWidgets("Compact search survives resize, opens an article and returns to results", (
    tester,
  ) async {
    await _pump(tester);
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.text("Pilot guides"), findsNothing);
    expect(find.text("App & reference"), findsNothing);
    await tester.enterText(find.byType(TextField), "slot");
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text("High slots"), findsOneWidget);
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDrawer), findsOneWidget);
    expect(find.text("slot"), findsOneWidget);
    await tester.tap(find.text("High slots"));
    await tester.pumpAndSettle();
    expect(find.text("High slot weapons", findRichText: true), findsOneWidget);
    expect(find.text("Report issue"), findsOneWidget);
    final search = tester.getRect(find.byType(TextField));
    final contents = tester.getRect(find.byType(ConfigListPanel));
    expect(contents.left, search.left);
    expect(contents.right, search.right);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text("High slots"), findsOneWidget);
    await tester.tap(find.byTooltip("Clear search"));
    await tester.pumpAndSettle();
    expect(find.byType(ManualDirectory), findsOneWidget);
  });
  testWidgets("Manual home and nested folders use two ordered columns without headings", (
    tester,
  ) async {
    await _pump(tester, width: 1200);
    final tiles = find.descendant(
      of: find.byType(ManualDirectory),
      matching: find.byWidgetPredicate((widget) => widget is InkWell && widget.onTap != null),
    );
    void checkColumns(String first, String second) {
      expect(find.descendant(of: tiles.first, matching: find.text(first)), findsOneWidget);
      expect(find.descendant(of: tiles.last, matching: find.text(second)), findsOneWidget);
      final left = tester.getRect(tiles.first);
      final right = tester.getRect(tiles.last);
      expect(left.left, lessThan(right.left));
      expect(left.top, right.top);
      expect(left.bottom, right.bottom);
      final rows = find.descendant(of: tiles, matching: find.byType(ListTile));
      expect(tester.getCenter(rows.first).dy, tester.getCenter(rows.last).dy);
    }

    checkColumns("Fitting", "Reference");
    expect(find.text("PILOT GUIDES"), findsNothing);
    expect(find.text("APP & REFERENCE"), findsNothing);
    await tester.tapAt(tester.getRect(tiles.last).bottomCenter - const Offset(0, 2));
    await tester.pumpAndSettle();
    expect(find.text("No manual entries"), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(tiles.first);
    await tester.pumpAndSettle();
    checkColumns("Modules and Slots", "Advanced");
    expect(find.text("CONTENTS"), findsNothing);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(find.text("Contents"), findsNothing);
    expect(
      tester.getTopLeft(find.text("Modules and Slots")).dy,
      lessThan(tester.getTopLeft(find.text("Advanced")).dy),
    );
  });
  testWidgets("Compact article shows its title only in the app bar and prefills feedback", (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text("Fitting"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Modules and Slots"));
    await tester.pumpAndSettle();
    final titles = find.text("Modules and Slots", findRichText: true);
    expect(titles, findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: titles), findsOneWidget);
    expect(find.byType(ManualArticle), findsOneWidget);
    await tester.tap(find.byIcon(Icons.flag_outlined));
    await tester.pumpAndSettle();
    expect(find.text("/manual/fitting/modules"), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField).first).controller!.text,
      "Modules and Slots",
    );
    await tester.enterText(find.byType(TextFormField).last, "Correction");
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(find.text("Correction"), findsOneWidget);
  });
  testWidgets("Chinese chapters adapt at 900 pixels with large type", (tester) async {
    await _pump(tester, width: 900, language: "zh", scale: 1.5);
    expect(find.byType(NavigationDrawer), findsOneWidget);
    expect(find.text("飞行员指南"), findsNothing);
    expect(find.text("应用与参考"), findsNothing);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationDrawer), findsNothing);
    expect(find.text("配装"), findsOneWidget);
  });
}
