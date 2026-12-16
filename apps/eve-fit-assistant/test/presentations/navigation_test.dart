@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:eve_fit_assistant/components/navigation/app_bottom_navigation_bar.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart";
import "package:eve_fit_assistant/features/fit_io/import_dialog.dart";
import "package:eve_fit_assistant/pages/fit-list/page.dart";
import "package:eve_fit_assistant/pages/router.dart";
import "package:eve_fit_assistant/pages/workspace/data_update_banner.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/fit/service.dart";
import "package:eve_fit_assistant/storage/repo/batch_data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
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

  testWidgets("switching layouts resets navigation and isolates fitting access", (tester) async {
    final router = AppRouter();
    addTearDown(router.dispose);
    final container = ProviderContainer.test(
      overrides: [
        availableAppReleaseProvider.overrideWith((_) async => const None()),
        batchDataUpdateControllerProvider.overrideWithValue(const BatchDataUpdateStatus.unknown()),
        unreadAnnouncementCountProvider.overrideWithValue(0),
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
