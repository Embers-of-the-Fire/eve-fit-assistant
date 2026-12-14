import "package:eve_fit_assistant/components/wizard/wizard.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/welcome/presentation_step.dart";
import "package:eve_fit_assistant/features/welcome/setup_flow.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

Widget _host(PresentationStepPage child) => MaterialApp(
  locale: const Locale("en"),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: ThemeData(extensions: const [WizardTokens.standard]),
  home: child,
);

void main() {
  testWidgets("fresh setup promotes the new UI and offers legacy as a text action", (
    tester,
  ) async {
    final selections = <AppPresentation>[];
    var back = false;
    var skipped = false;

    await tester.pumpWidget(
      _host(
        PresentationStepPage(
          mode: SetupFlowMode.freshInstall,
          currentPresentation: AppPresentation.multipurpose,
          onSelect: selections.add,
          onKeepCurrent: () {},
          onSkip: () => skipped = true,
          onBack: () => back = true,
        ),
      ),
    );

    expect(find.text("Select UI style"), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, "Use new UI"));
    await tester.tap(find.widgetWithText(TextButton, "Use legacy UI"));
    await tester.tap(find.widgetWithText(TextButton, "Back"));
    await tester.tap(find.widgetWithText(TextButton, "Skip"));

    expect(selections, [AppPresentation.multipurpose, AppPresentation.legacy]);
    expect(back, isTrue);
    expect(skipped, isTrue);
  });

  testWidgets("upgrade setup can try the new UI, keep legacy, or dismiss once", (tester) async {
    final selections = <AppPresentation>[];
    var keptCurrent = false;
    var dismissed = false;

    await tester.pumpWidget(
      _host(
        PresentationStepPage(
          mode: SetupFlowMode.upgrade,
          currentPresentation: AppPresentation.legacy,
          onSelect: selections.add,
          onKeepCurrent: () => keptCurrent = true,
          onSkip: () => dismissed = true,
        ),
      ),
    );

    expect(find.text("Try new UI"), findsWidgets);
    expect(find.text("Not now"), findsOneWidget);
    expect(find.text("Back"), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, "Try new UI"));
    await tester.tap(find.widgetWithText(TextButton, "Keep legacy UI"));
    await tester.tap(find.widgetWithText(TextButton, "Not now"));

    expect(selections, [AppPresentation.multipurpose]);
    expect(keptCurrent, isTrue);
    expect(dismissed, isTrue);
  });

  testWidgets("an existing multipurpose user is offered keep-current wording", (tester) async {
    var keptCurrent = false;

    await tester.pumpWidget(
      _host(
        PresentationStepPage(
          mode: SetupFlowMode.upgrade,
          currentPresentation: AppPresentation.multipurpose,
          onSelect: (_) {},
          onKeepCurrent: () => keptCurrent = true,
          onSkip: () {},
        ),
      ),
    );

    expect(find.text("Keep legacy UI"), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, "Keep current UI"));
    expect(keptCurrent, isTrue);
  });
}
