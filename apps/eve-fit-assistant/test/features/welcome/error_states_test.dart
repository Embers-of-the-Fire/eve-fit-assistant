@TestOn("vm")
library;

import "dart:io";
import "dart:typed_data";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/data/l10n/app_localizations.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/features/welcome/multi_provisioner_state.dart";
import "package:eve_fit_assistant/features/welcome/navigation_error.dart";
import "package:eve_fit_assistant/features/welcome/provisioning_step.dart";
import "package:eve_fit_assistant/storage/repo/assets.dart";
import "package:eve_fit_assistant/storage/repo/checkout_service.dart";
import "package:eve_fit_assistant/storage/repo/generation_nav.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";
import "package:mocktail/mocktail.dart";

class MockRemoteCatalog extends Mock implements RemoteCatalogService {}

class MockAssetStore extends Mock implements AssetStore {}

class MockCheckoutService extends Mock implements CheckoutService {}

Widget localized(Widget child) => MaterialApp(
  locale: const Locale("en"),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  setUpAll(() {
    final directory = Directory.systemTemp.createTempSync("efa_welcome_log_");
    GlobalLogger.init(directory.path, enableDebugLog: false);
  });

  testWidgets("navigation retry is shown only for a retryable failure", (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      localized(
        WelcomeNavigationError(
          failure: GenerationNavError(error: Errors.networkUnavailable(), retryable: true),
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.text("Network unavailable"), findsOneWidget);
    await tester.tap(find.text("Retry"));
    expect(retries, 1);

    await tester.pumpWidget(
      localized(
        WelcomeNavigationError(
          failure: GenerationNavError(error: Errors.catalogNotFound(path: ""), retryable: false),
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.text("Retry"), findsNothing);
  });

  testWidgets("unknown identities retain their numeric details", (tester) async {
    await tester.pumpWidget(
      localized(
        WelcomeNavigationError(
          failure: const GenerationNavError(
            error: ErrorInfo(id: 4294967295, tag: "future.navigation.failure"),
            retryable: false,
          ),
          onRetry: () {},
        ),
      ),
    );
    expect(find.text("Something went wrong"), findsOneWidget);
    await tester.tap(find.text("Error details"));
    await tester.pump();
    expect(find.text("ErrorID 4294967295 · future.navigation.failure"), findsOneWidget);
  });

  testWidgets("welcome provisioning maps malformed bytes before downloading", (tester) async {
    final remote = MockRemoteCatalog();
    when(
      () => remote.fetchResourceIndex("snapshot"),
    ).thenAnswer((_) async => Right(Uint8List.fromList([255])));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteCatalogServiceProvider.overrideWithValue(remote),
          assetStoreProvider.overrideWithValue(MockAssetStore()),
          checkoutServiceProvider.overrideWithValue(MockCheckoutService()),
        ],
        child: localized(
          ProvisioningStepPage(
            channel: Channel.testing,
            channelName: "testing",
            generationHash: "generation",
            targets: IList(const [
              ProvisioningTarget(
                serverId: "server",
                displayName: "Server",
                snapshotHash: "snapshot",
              ),
            ]),
            onComplete: () {},
            onBack: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.textContaining("InvalidProtocolBufferException"), findsNothing);
    expect(find.text("Retry"), findsNothing);
    final view = tester.widget<AppErrorView>(find.byType(AppErrorView));
    expect(view.error.id, ErrorIds.welcomeProvisioningIndexInvalid);
    await tester.pumpWidget(const SizedBox());
  });

  test("partial welcome success retains counts and successful checkout IDs", () {
    final state = MultiProvisionerComplete(
      checkoutIds: IList(const ["installed"]),
      failedBlobs: IList(const ["resource"]),
      failedServers: IList(const ["server"]),
    );
    expect(state.checkoutIds, IList(const ["installed"]));
    expect(state.warning!.id, ErrorIds.welcomeProvisioningIncomplete);
    expect(state.warning!.attributes, {"blob_count": 1, "server_count": 1});
    expect(MultiProvisionerComplete(checkoutIds: IList(const ["installed"])).warning, isNull);
  });

  testWidgets("welcome retry executes another fetch and honors the next failure metadata", (
    tester,
  ) async {
    final remote = MockRemoteCatalog();
    var attempts = 0;
    when(() => remote.fetchResourceIndex("snapshot")).thenAnswer((_) async {
      attempts++;
      return attempts == 1
          ? const Left(CatalogNetworkError(message: "private exception"))
          : const Left(CatalogNotFoundError());
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          remoteCatalogServiceProvider.overrideWithValue(remote),
          assetStoreProvider.overrideWithValue(MockAssetStore()),
          checkoutServiceProvider.overrideWithValue(MockCheckoutService()),
        ],
        child: localized(
          ProvisioningStepPage(
            channel: Channel.testing,
            channelName: "testing",
            generationHash: "generation",
            targets: IList(const [
              ProvisioningTarget(
                serverId: "server",
                displayName: "Server",
                snapshotHash: "snapshot",
              ),
            ]),
            onComplete: () {},
            onBack: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining("private exception"), findsNothing);
    await tester.tap(find.text("Retry"));
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    expect(find.text("Retry"), findsNothing);
    final view = tester.widget<AppErrorView>(find.byType(AppErrorView));
    expect(view.error.id, ErrorIds.catalogNotFound);
    await tester.pumpWidget(const SizedBox());
  });
}
