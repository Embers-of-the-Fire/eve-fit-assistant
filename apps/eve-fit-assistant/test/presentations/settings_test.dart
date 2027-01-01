import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/account/providers.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/remote_content/cadence.dart";
import "package:eve_fit_assistant/pages/setting/data/storage.dart";
import "package:eve_fit_assistant/presentations/multipurpose/settings/page.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/repo/batch_data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/release_sync.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart" show None;
import "package:package_info_plus/package_info_plus.dart";

class _Updates extends BatchDataUpdateController {
  @override
  BatchDataUpdateStatus build() => const BatchDataUpdateStatus.unknown();
  @override
  Future<void> ensureCheck() async {}
}

void main() {
  for (final locale in ["en", "zh"]) {
    testWidgets("desktop settings at 150%: search and open each group ($locale)", (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(900, 740);
      addTearDown(tester.view.reset);
      PackageInfo.setMockInitialValues(
        appName: "EFA",
        packageName: "dev.efa",
        version: "1.0.0",
        buildNumber: "1",
        buildSignature: "",
      );
      final settings = AppSetting.fromJson({
        "locale": locale,
        "fontScale": 1.5,
        "remoteContent": {"channel": "testing", "cadence": "monthly"},
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appSettingServiceProvider.overrideWithValue(settings),
            platformIdentityProvider.overrideWith((_) => Stream.value(null)),
            localizationDbAvailabilityProvider(
              locale,
            ).overrideWith((_) async => const LocalizationDbAvailable()),
            unreadAnnouncementCountProvider.overrideWithValue(2),
            activeCheckoutProvider.overrideWithValue(const None()),
            appReleaseCheckStatusProvider.overrideWith((_) => const ReleaseCheckUpToDate()),
            batchDataUpdateControllerProvider.overrideWith(_Updates.new),
            storageOverviewProvider.overrideWith(
              (_) async => const StorageOverview(
                fileCount: 2,
                totalSize: 100,
                downloadedCount: 1,
                downloadedSize: 80,
                onDemandCount: 1,
                onDemandSize: 20,
              ),
            ),
            storageChannelOverviewProvider(
              "testing",
            ).overrideWith((_) async => (generationHash: null, headMeta: null)),
            dataReadinessProvider.overrideWithValue(const DataReadinessState.idle()),
            nativeFitEngineServiceProvider.overrideWithValue(
              const NativeFitEngineState.notInitialized(),
            ),
          ],
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: const Scaffold(
              body: Padding(padding: EdgeInsets.only(left: 92), child: DesktopSettingsPage()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(tester.element(find.byType(DesktopSettingsPage)));
      expect(find.text(l.settingsPreviewName), findsOneWidget);
      final search = find.byType(TextField);
      await tester.enterText(search, "zzzzzz");
      await tester.pumpAndSettle();
      expect(find.text(l.settingsNoMatches), findsOneWidget);
      Future<void> open(String group, String row) async {
        await tester.enterText(search, group);
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.text(row), findsWidgets);
        expect(tester.takeException(), isNull);
      }

      await open(l.settingsShips, l.settingsModels);
      await open(l.settingsData, l.settingsFrequency);
      final cadence = tester.widget<DropdownButton<DataCadence>>(
        find.byType(DropdownButton<DataCadence>),
      );
      expect(cadence.value, DataCadence.immediate);
      expect(cadence.onChanged, isNull);
      expect(settings.remoteContent.cadence, "monthly");
      await open(l.settingsStorage, l.settingsClear);
      final clear = find.text(l.settingsClearAction);
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(find.text(l.storageClearAllConfirm), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await open(l.accountPageTitle, l.settingsSignedOut);
      await open(l.settingsAboutGroup, l.settingsVersionDetails);
      await open(l.settingsHelp, l.settingsFeedbackAction);
    });
  }
}
