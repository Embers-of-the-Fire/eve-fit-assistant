@TestOn("vm")
library;

import "package:eve_fit_assistant/config/locale.dart" as app_locale;
import "package:eve_fit_assistant/config/storage_root.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/features/welcome/language_step.dart";
import "package:eve_fit_assistant/features/welcome/page.dart";
import "package:eve_fit_assistant/features/welcome/presentation_step.dart";
import "package:eve_fit_assistant/features/welcome/setup_flow.dart";
import "package:eve_fit_assistant/features/welcome/welcome_gate.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

class _TestAppSettingService extends AppSettingService {
  _TestAppSettingService(this._initial);

  final AppSetting _initial;

  @override
  AppSetting build() => _initial;

  @override
  void update(AppSetting Function(AppSetting) updater) => state = updater(state);
}

AppSetting _setting({
  bool welcomeCompleted = false,
  AppPresentation presentation = AppPresentation.multipurpose,
  Map<String, int> acknowledgements = const {},
}) => AppSetting(
  locale: app_locale.Locale.en,
  enableDebugLog: false,
  shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
  showCheckoutImpactWarnings: true,
  typeListReturnBehavior: TypeListReturnBehavior.previousPage,
  developerMode: false,
  welcomeCompleted: welcomeCompleted,
  presentation: presentation,
  setupStepAcknowledgements: acknowledgements,
);

void main() {
  Future<void> pumpGate(WidgetTester tester, _TestAppSettingService service) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appSettingServiceProvider.overrideWith(() => service)],
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: WelcomeGate(child: Text("application")),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> finishTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
  }

  testWidgets("an existing install receives only the presentation upgrade step", (tester) async {
    final service = _TestAppSettingService(
      _setting(welcomeCompleted: true, presentation: AppPresentation.legacy),
    );
    await pumpGate(tester, service);

    expect(find.text("Legacy UI"), findsOneWidget);
    expect(find.byType(PresentationStepPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byType(LanguageStepPage), findsNothing);
    expect(find.text("application"), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await finishTransition(tester);

    expect(service.state.presentation, AppPresentation.multipurpose);
    expect(service.state.setupStepAcknowledgements[presentationSetupStepId], 1);
    expect(find.text("application"), findsOneWidget);
  });

  testWidgets("keeping legacy enters the app without changing the presentation", (tester) async {
    final service = _TestAppSettingService(
      _setting(welcomeCompleted: true, presentation: AppPresentation.legacy),
    );
    await pumpGate(tester, service);

    await tester.tap(find.text("Legacy UI"));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await finishTransition(tester);

    expect(service.state.presentation, AppPresentation.legacy);
    expect(service.state.setupStepAcknowledgements[presentationSetupStepId], 1);
    expect(find.text("application"), findsOneWidget);
  });

  testWidgets("not now preserves the UI and does not remind on the next launch", (tester) async {
    final service = _TestAppSettingService(
      _setting(welcomeCompleted: true, presentation: AppPresentation.legacy),
    );
    await pumpGate(tester, service);

    await tester.tap(find.widgetWithText(TextButton, "Not now"));
    await finishTransition(tester);

    expect(service.state.presentation, AppPresentation.legacy);
    expect(service.state.setupStepAcknowledgements[presentationSetupStepId], 1);
    expect(find.byType(PresentationStepPage), findsNothing);

    final nextLaunch = _TestAppSettingService(service.state);
    await pumpGate(tester, nextLaunch);
    await finishTransition(tester);

    expect(find.byType(PresentationStepPage), findsNothing);
    expect(find.text("application"), findsOneWidget);
  });

  testWidgets("a fully acknowledged upgrade opens the application directly", (tester) async {
    final service = _TestAppSettingService(
      _setting(
        welcomeCompleted: true,
        presentation: AppPresentation.legacy,
        acknowledgements: const {presentationSetupStepId: 1},
      ),
    );
    await pumpGate(tester, service);

    expect(find.byType(PresentationStepPage), findsNothing);
    expect(find.text("application"), findsOneWidget);
  });

  testWidgets("fresh setup defaults to new UI and can select legacy", (tester) async {
    final service = _TestAppSettingService(_setting());
    await pumpGate(tester, service);

    await tester.tap(find.byIcon(Icons.keyboard_double_arrow_right));
    await tester.pump();
    expect(find.byType(LanguageStepPage), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await tester.pump();
    expect(find.byType(PresentationStepPage), findsOneWidget);
    expect(service.state.presentation, AppPresentation.multipurpose);

    await tester.tap(find.widgetWithText(TextButton, "Back"));
    await tester.pump();
    expect(find.byType(LanguageStepPage), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await tester.pump();
    expect(find.byType(PresentationStepPage), findsOneWidget);

    await tester.tap(find.text("Legacy UI"));
    await tester.pump();
    expect(service.state.presentation, AppPresentation.multipurpose);
    await tester.tap(find.widgetWithText(FilledButton, "Continue"));
    await tester.pump();

    expect(service.state.presentation, AppPresentation.legacy);
    expect(service.state.welcomeCompleted, isFalse);
    expect(service.state.setupStepAcknowledgements[presentationSetupStepId], 1);

    // Dispose the next, network-backed channel step; this test ends at the
    // presentation boundary.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets("skipping fresh setup acknowledges offered steps without a rerun", (tester) async {
    final service = _TestAppSettingService(_setting());
    await pumpGate(tester, service);

    await tester.tap(find.byTooltip("Skip"));
    await finishTransition(tester);

    expect(service.state.welcomeCompleted, isTrue);
    expect(service.state.presentation, AppPresentation.multipurpose);
    final acknowledgements = service.state.setupStepAcknowledgements;
    for (final step in buildSetupStepRegistry(storageRootEditable: storageRootEditable)) {
      if (!step.isApplicable) continue;
      expect(acknowledgements[step.id], step.revision);
    }
    expect(find.text("application"), findsOneWidget);
  });
}
