@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:efa_error/efa_error.dart";
import "package:efa_proto/release_index.pb.dart";
import "package:eve_fit_assistant/components/efa_tokens.dart";
import "package:eve_fit_assistant/components/list/config_list.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/announcements/repository/repository.dart"
    show unreadAnnouncementCountProvider;
import "package:eve_fit_assistant/pages/view.dart" show VersionPage;
import "package:eve_fit_assistant/presentations/legacy/version/page.dart";
import "package:eve_fit_assistant/presentations/multipurpose/version/page.dart";
import "package:eve_fit_assistant/storage/repo/errors.dart";
import "package:eve_fit_assistant/storage/repo/models/models.dart" show CheckoutRegistryEntry;
import "package:eve_fit_assistant/storage/repo/models/remote_app_release.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart"
    show activeCheckoutProvider, appReleaseCheckStatusProvider, repoServiceProvider;
import "package:eve_fit_assistant/storage/repo/release_sync.dart";
import "package:eve_fit_assistant/storage/repo/service.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";
import "package:mocktail/mocktail.dart";
import "package:package_info_plus/package_info_plus.dart";

class _MockRepoService extends Mock implements RepoService {}

class _Settings extends AppSettingService {
  _Settings(this.mode);

  final AppPresentation mode;

  @override
  AppSetting build() => AppSetting.fromJson({"locale": "en", "presentation": mode.name});

  @override
  void update(AppSetting Function(AppSetting) updater) => state = updater(state);
}

final _activeCheckout = CheckoutRegistryEntry(
  channel: "stable",
  serverId: "Tranquility",
  resourceSnapshotHash: "snapshot",
  createdAt: "2026-01-01T00:00:00Z",
  name: IMap(const {"en": "Tranquility", "zh": "宁静"}),
);

Future<void> _pump(
  WidgetTester tester, {
  AppPresentation mode = AppPresentation.multipurpose,
  double width = 1200,
  String language = "en",
  double scale = 1,
  ReleaseCheckStatus status = const ReleaseCheckUpToDate(),
  RepoService? repoService,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 900);
  addTearDown(tester.view.reset);
  const tokens = EfaTokens.dark();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appSettingServiceProvider.overrideWith(() => _Settings(mode)),
        activeCheckoutProvider.overrideWithValue(Some(_activeCheckout)),
        unreadAnnouncementCountProvider.overrideWithValue(2),
        appReleaseCheckStatusProvider.overrideWith((_) => status),
        if (repoService != null) repoServiceProvider.overrideWith((_) => repoService),
      ],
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
        home: const VersionPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _resize(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    final directory = Directory.systemTemp.createTempSync("efa_version_test_log_");
    GlobalLogger.init(directory.path, enableDebugLog: false);
    PackageInfo.setMockInitialValues(
      appName: "EVE Fit Assistant",
      packageName: "dev.efa_tech.eve_fit_assistant",
      version: "1.0.0-beta.11",
      buildNumber: "5009",
      buildSignature: "test",
    );
  });

  testWidgets("multipurpose version switches between Console and Material layouts", (tester) async {
    await _pump(tester);

    expect(find.byType(MultipurposeVersionPage), findsOneWidget);
    expect(find.byType(LegacyVersionPage), findsNothing);
    expect(find.byType(ConsolePanel), findsNWidgets(4));
    expect(find.text("Version"), findsNWidgets(2));
    expect(find.text("APPLICATION"), findsOneWidget);
    expect(find.text("DATA MANAGEMENT"), findsOneWidget);
    expect(find.text("dev.efa_tech.eve_fit_assistant"), findsOneWidget);
    expect(find.text("Tranquility"), findsOneWidget);
    expect(find.text("Release Notes"), findsOneWidget);
    expect(find.byType(Badge), findsOneWidget);
    final gradientDividers = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(MultipurposeVersionPage),
            matching: find.byType(DecoratedBox),
          ),
        )
        .where(
          (box) =>
              box.decoration is BoxDecoration && (box.decoration as BoxDecoration).gradient != null,
        );
    expect(gradientDividers, isEmpty);
    final supportLabel = tester.getRect(find.text("SUPPORT & RELEASES"));
    final releaseTile = tester.getRect(find.widgetWithText(ListTile, "Release Notes"));
    expect(releaseTile.top - supportLabel.bottom, greaterThanOrEqualTo(5.99));

    await _resize(tester, 360);

    expect(find.byType(ConsolePanel), findsNothing);
    expect(find.text("Version"), findsOneWidget);
    expect(find.text("Application"), findsOneWidget);
    expect(find.text("Data Management"), findsOneWidget);
    expect(find.text("dev.efa_tech.eve_fit_assistant"), findsOneWidget);
    final wrappedLabelCenter = tester.getCenter(find.text("Resource Resolution Version"));
    final valueCenter = tester.getCenter(find.text("3"));
    expect(wrappedLabelCenter.dy, moreOrLessEquals(valueCenter.dy, epsilon: 0.01));
    expect(tester.takeException(), isNull);

    await _resize(tester, 1200);
    expect(find.byType(ConsolePanel), findsNWidgets(4));
    expect(find.text("Version"), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets("update availability keeps the approved action hierarchy", (tester) async {
    await _pump(
      tester,
      status: ReleaseCheckUpdateAvailable(
        release: RemoteAppRelease(
          releaseId: "rel-2",
          version: "1.0.0-beta.12",
          snapshotHash: "release_snapshot",
          index: ReleaseIndex(schemaVersion: 1, id: "rel-2", version: "1.0.0-beta.12"),
        ),
      ),
    );

    expect(find.text("v1.0.0-beta.12 Available"), findsOneWidget);
    expect(find.text("View update"), findsOneWidget);
    expect(find.text("You can also download this update manually."), findsOneWidget);

    await _resize(tester, 360);
    expect(find.text("View update"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("update check busy and failure states survive layout switches", (tester) async {
    final syncCompleter = Completer<Either<RepoFailure, Unit>>();
    final repoService = _MockRepoService();
    when(
      () => repoService.syncChannelGeneration(any()),
    ).thenAnswer((_) => syncCompleter.future);
    await _pump(tester, width: 360, repoService: repoService);

    await tester.tap(find.text("Check"));
    await tester.pump();
    expect(find.text("Checking for updates…"), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    tester.view.physicalSize = const Size(1200, 900);
    await tester.pump();
    expect(find.text("Checking for updates…"), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    verify(() => repoService.syncChannelGeneration("stable")).called(1);

    syncCompleter.complete(
      Left(RepoFailure(error: Errors.networkUnavailable(), canRetry: true)),
    );
    await tester.pump();
    await tester.pump();
    final message = formatInlineError(Errors.networkUnavailable(), locale: "en");
    expect(find.text(message), findsOneWidget);
    expect(find.text("Retry"), findsOneWidget);

    await _resize(tester, 360);
    expect(find.text(message), findsOneWidget);
    expect(find.text("Retry"), findsOneWidget);
    expect(find.text("You're on the latest version"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("scaled Chinese supports developer unlock in compact layout", (tester) async {
    await _pump(tester, width: 360, language: "zh", scale: 1.3);

    expect(find.text("版本信息"), findsOneWidget);
    expect(find.text("应用信息"), findsOneWidget);
    expect(find.text("宁静"), findsOneWidget);
    expect(find.text("Developer Settings"), findsNothing);
    expect(find.text("开发者设置"), findsNothing);

    for (var index = 0; index < 5; index++) {
      await tester.tap(find.text("1.0.0-beta.11"));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();

    expect(find.text("启用开发者模式？"), findsOneWidget);
    await tester.tap(find.text("确认"));
    await tester.pumpAndSettle();

    expect(find.text("Developer Settings"), findsOneWidget);
    expect(find.text("Diagnostics and experimental tools"), findsOneWidget);
    expect(find.text("开发者设置"), findsNothing);
    expect(tester.takeException(), isNull);

    await _resize(tester, 1200);
    final developerLabel = tester.getRect(find.text("DEVELOPER"));
    final developerTile = tester.getRect(find.widgetWithText(ListTile, "Developer Settings"));
    expect(developerTile.top - developerLabel.bottom, greaterThanOrEqualTo(5.99));
    expect(tester.takeException(), isNull);
  });

  testWidgets("legacy presentation retains the existing card page", (tester) async {
    await _pump(tester, mode: AppPresentation.legacy);

    expect(find.byType(LegacyVersionPage), findsOneWidget);
    expect(find.byType(MultipurposeVersionPage), findsNothing);
    expect(find.byType(Card), findsWidgets);
    expect(find.text("Version"), findsOneWidget);
    expect(find.text("APPLICATION"), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
