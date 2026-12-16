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
  testWidgets("fresh setup keeps the recommendation visible when selecting legacy", (tester) async {
    final selections = <AppPresentation>[];
    var back = false;
    var skipped = false;

    await tester.pumpWidget(
      _host(
        PresentationStepPage(
          mode: SetupFlowMode.freshInstall,
          currentPresentation: AppPresentation.multipurpose,
          onSelect: selections.add,
          onSkip: () => skipped = true,
          onBack: () => back = true,
        ),
      ),
    );

    expect(find.text("Choose your interface"), findsOneWidget);
    final newUI = find.widgetWithText(WizardOptionTile, "New UI");
    expect(tester.widget<WizardOptionTile>(newUI).selected, isTrue);
    await tester.tap(find.text("Legacy UI"));
    await tester.pump();
    expect(tester.widget<WizardOptionTile>(newUI).selected, isFalse);
    expect(find.descendant(of: newUI, matching: find.text("Recommended")), findsOneWidget);
    expect(selections, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await tester.tap(find.widgetWithText(TextButton, "Back"));
    await tester.tap(find.widgetWithText(TextButton, "Skip"));

    expect(selections, [AppPresentation.legacy]);
    expect(back, isTrue);
    expect(skipped, isTrue);
  });

  testWidgets("upgrade can switch back to the recommendation before confirming", (tester) async {
    final selections = <AppPresentation>[];
    var dismissed = false;

    await tester.pumpWidget(
      _host(
        PresentationStepPage(
          mode: SetupFlowMode.upgrade,
          currentPresentation: AppPresentation.legacy,
          onSelect: selections.add,
          onSkip: () => dismissed = true,
        ),
      ),
    );

    expect(find.text("Meet the new interface"), findsOneWidget);
    expect(find.text("Not now"), findsOneWidget);
    expect(find.text("Back"), findsNothing);
    await tester.tap(find.text("Legacy UI"));
    await tester.pump();
    await tester.tap(find.text("New UI"));
    await tester.pump();
    expect(selections, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await tester.tap(find.widgetWithText(TextButton, "Not now"));

    expect(selections, [AppPresentation.multipurpose]);
    expect(dismissed, isTrue);
  });

  testWidgets("returning to setup restores the confirmed choice", (tester) async {
    await tester.pumpWidget(
      _host(
        PresentationStepPage(
          mode: SetupFlowMode.freshInstall,
          currentPresentation: AppPresentation.legacy,
          onSelect: (_) {},
          onSkip: () {},
        ),
      ),
    );

    final legacy = find.widgetWithText(WizardOptionTile, "Legacy UI");
    expect(tester.widget<WizardOptionTile>(legacy).selected, isTrue);
  });
}
