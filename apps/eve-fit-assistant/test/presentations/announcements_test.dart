import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/announcements/models/models.dart";
import "package:eve_fit_assistant/features/announcements/repository/body_provider.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/announcements/state/state.dart";
import "package:eve_fit_assistant/pages/view.dart";
import "package:eve_fit_assistant/presentations/legacy/announcements/feed_page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/announcements/reader.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

class _Store extends Fake implements DocStore {
  @override
  Future<void> write(String key, String value) async {}
}

class _Settings extends AppSettingService {
  _Settings(this.mode);
  final AppPresentation mode;

  @override
  AppSetting build() => AppSetting.fromJson({"locale": "en", "presentation": mode.name});
}

Future<void> _pump(
  WidgetTester tester, {
  AppPresentation mode = AppPresentation.multipurpose,
  double width = 900,
  String language = "en",
  double scale = 1,
  Widget home = const AnnouncementFeedPage(),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingServiceProvider.overrideWith(() => _Settings(mode)),
        appVersionProvider.overrideWith((_) async => "1.0.0"),
        announcementStateStoreProvider.overrideWithValue(AnnouncementStateStore(store: _Store())),
        announcementFeedProvider.overrideWith((ref) async {
          final read = ref.watch(announcementStateServiceProvider).readIds;
          return [
            for (final id in ["First", "Second"])
              AnnouncementRecord(
                id: id,
                title: id,
                summary: "Preview $id",
                bodyHash: id,
                source: AnnouncementEntrySource.bundled,
                publishedAt: DateTime.utc(2026),
                localeCode: language,
                isRead: read.contains(id),
              ),
          ];
        }),
        announcementBodyProvider.overrideWith((_, id) async => "Body $id"),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale(language),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("wide selection survives resizing and read actions update the inbox", (tester) async {
    await _pump(tester);
    expect(find.text("2 unread"), findsOneWidget);
    expect(find.text("Body First", findRichText: true), findsOneWidget);
    await tester.tap(find.text("Second"));
    await tester.pumpAndSettle();
    expect(find.text("1 unread"), findsOneWidget);
    await tester.tap(find.text("Mark all read"));
    await tester.pumpAndSettle();
    expect(find.text("0 unread"), findsOneWidget);
    await tester.tap(find.text("Mark all unread"));
    await tester.pumpAndSettle();
    expect(find.text("2 unread"), findsOneWidget);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();
    expect(find.text("Body Second", findRichText: true), findsOneWidget);
    expect(find.text("Second"), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementReader), findsNothing);
    expect(find.text("Preview First"), findsOneWidget);
  });

  testWidgets("compact deep link returns to a scaled Chinese list", (tester) async {
    await _pump(
      tester,
      width: 360,
      language: "zh",
      scale: 1.5,
      home: const AnnouncementFeedPage(initialRecordId: "Second"),
    );
    expect(find.text("Body Second", findRichText: true), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text("全部标为已读"), findsOneWidget);
    await tester.tap(find.text("First"));
    await tester.pumpAndSettle();
    expect(find.text("Body First", findRichText: true), findsOneWidget);
  });

  testWidgets("legacy route keeps the original feed", (tester) async {
    await _pump(tester, mode: AppPresentation.legacy, width: 600);
    expect(find.byType(LegacyAnnouncementFeedPage), findsOneWidget);
    expect(find.byType(AnnouncementReader), findsNothing);
  });

  for (final width in [360.0, 1200.0]) {
    testWidgets("startup persists the preference before opening details at $width", (tester) async {
      final events = <String>[];
      await _pump(
        tester,
        width: width,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => showStartupAnnouncement(
                context,
                ref,
                title: "Notice",
                informationText: null,
                bodyMarkdown: "**Update**",
                onPersistPreference: ({required dontShowAgain}) =>
                    events.add("dismiss:$dontShowAgain"),
                onShowDetail: () => events.add("details"),
              ),
              child: const Text("Start"),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Start"));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.tap(find.text("Show Details"));
      await tester.pumpAndSettle();
      expect(events, ["dismiss:true", "details"]);
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}
