import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/pages/view.dart";
import "package:eve_fit_assistant/presentations/legacy/report/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/report/page.dart";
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

Future<void> _pump(
  WidgetTester tester, {
  AppPresentation mode = AppPresentation.multipurpose,
  double width = 1200,
  String language = "en",
  double scale = 1,
  int initialTab = 0,
  String? dialog,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
  const tokens = EfaTokens.dark();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appSettingServiceProvider.overrideWith(() => _Settings(mode))],
      child: MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: tokens.colorScheme(const Color(0xFF0A1A2A)),
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale(language),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: ReportFeedbackPage(initialTab: initialTab, dialog: dialog),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 800);
  await tester.pumpAndSettle();
}

AppLocalizations _loc(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(ReportFeedbackPage)));

void main() {
  testWidgets("wide forms validate and preserve the selected tab and input when resized", (
    tester,
  ) async {
    await _pump(tester);
    final loc = _loc(tester);
    expect(find.byType(MultipurposeReportFeedbackPage), findsOneWidget);
    expect(find.byType(LegacyReportFeedbackPage), findsNothing);
    expect(find.byType(TabBar), findsNothing);
    expect(find.byKey(const ValueKey("report-type-bug")), findsOneWidget);
    expect(find.text("${loc.reportFieldTitle} *"), findsOneWidget);

    await tester.tap(find.text(loc.reportSubmitBug));
    await tester.pumpAndSettle();
    expect(find.text(loc.reportFieldTitleRequired), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey("report-type-feature")));
    await tester.pumpAndSettle();
    expect(find.text(loc.reportDetailsFeatureTitle), findsOneWidget);
    const titleKey = ValueKey("report-field-feature-title");
    await tester.enterText(find.byKey(titleKey), "Compare fits");

    await _resize(tester, 360);
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.byType(Card), findsNothing);
    expect(tester.widget<TextFormField>(find.byKey(titleKey)).controller!.text, "Compare fits");
    expect(find.text(loc.reportSubmitFeature), findsOneWidget);

    await _resize(tester, 1200);
    expect(find.byType(TabBar), findsNothing);
    expect(find.text(loc.reportDetailsFeatureTitle), findsOneWidget);
    expect(tester.widget<TextFormField>(find.byKey(titleKey)).controller!.text, "Compare fits");
  });

  testWidgets("compact AI feedback retains its detached transcript and metadata choices", (
    tester,
  ) async {
    await _pump(tester, width: 360, initialTab: 2, dialog: "Conversation");
    final loc = _loc(tester);
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text(loc.reportAgentDialogAttached), findsOneWidget);

    await tester.tap(find.text(loc.reportAgentDialogDetach));
    await tester.pumpAndSettle();
    expect(find.text(loc.reportAgentDialogAttached), findsNothing);
    await tester.enterText(find.byKey(const ValueKey("report-field-agent-title")), "AI response");
    await tester.enterText(find.byKey(const ValueKey("report-field-agent-body")), "Feedback body");
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

    await _resize(tester, 1200);
    expect(find.text(loc.reportDetailsAgentTitle), findsOneWidget);
    expect(find.text(loc.reportAgentDialogAttached), findsNothing);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey("report-field-agent-title")))
          .controller!
          .text,
      "AI response",
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey("report-field-agent-body")))
          .controller!
          .text,
      "Feedback body",
    );
  });

  testWidgets("scaled Chinese compact and wide forms stay within their bounds", (tester) async {
    await _pump(tester, width: 360, language: "zh", scale: 1.3, initialTab: 1);
    final loc = _loc(tester);
    expect(find.text(loc.reportSubmitFeature), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _resize(tester, 900);
    expect(find.text(loc.reportDetailsFeatureTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("legacy presentation keeps the original card form and submit action", (tester) async {
    await _pump(tester, mode: AppPresentation.legacy);
    final loc = _loc(tester);
    expect(find.byType(LegacyReportFeedbackPage), findsOneWidget);
    expect(find.byType(MultipurposeReportFeedbackPage), findsNothing);
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.byType(Card), findsWidgets);
    expect(find.text(loc.reportSubmit), findsOneWidget);
    expect(find.text("${loc.reportFieldTitle} *"), findsNothing);
    expect(find.byKey(const ValueKey("report-type-bug")), findsNothing);
  });
}
