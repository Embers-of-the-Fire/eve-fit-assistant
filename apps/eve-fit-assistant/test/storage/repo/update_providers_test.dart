@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/storage/fs/blob_store.dart";
import "package:eve_fit_assistant/storage/repo/batch_data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/data_update_service.dart";
import "package:eve_fit_assistant/storage/repo/data_update_status.dart";
import "package:eve_fit_assistant/storage/repo/errors.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/repo/repo_state.dart";
import "package:eve_fit_assistant/storage/repo/service.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";
import "package:mocktail/mocktail.dart";

class MockDataUpdateService extends Mock implements DataUpdateService {}

class MockBlobStore extends Mock implements BlobStore {}

class MockRepoService extends Mock implements RepoService {}

class TestRepoStateNotifier extends RepoStateNotifier {
  int initializations = 0;

  @override
  Future<void> initialize() async {
    initializations++;
  }
}

void main() {
  setUpAll(() {
    final directory = Directory.systemTemp.createTempSync("efa_update_provider_log_");
    GlobalLogger.init(directory.path, enableDebugLog: false);
  });

  late MockDataUpdateService service;
  late TestRepoStateNotifier repo;
  late ProviderContainer container;

  setUp(() {
    service = MockDataUpdateService();
    repo = TestRepoStateNotifier();
    container = ProviderContainer(
      overrides: [
        dataUpdateServiceProvider.overrideWithValue(service),
        activeCheckoutWatchProvider.overrideWith((ref) => const Stream.empty()),
        repoStateProvider.overrideWith(() => repo),
      ],
    );
    addTearDown(container.dispose);
  });

  const unknown = ErrorInfo(id: 4294967295, tag: "future.update.failure");

  test("checkout check preserves error identity and nonretryable metadata", () async {
    when(
      () => service.checkForCheckout("checkout"),
    ).thenAnswer((_) async => const DataUpdateCheckResult.failed(error: unknown, canRetry: false));
    final provider = checkoutUpdateControllerProvider("checkout");
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.notifier).check();
    final state = container.read(provider) as DataUpdateStatusFailed;
    expect(state.error, same(unknown));
    expect(state.canRetry, isFalse);
  });

  test("batch check preserves identity and aggregates explicit retryability", () async {
    when(() => service.checkAllCheckouts()).thenAnswer(
      (_) async => {
        "first": DataUpdateCheckResult.failed(error: Errors.networkUnavailable(), canRetry: true),
        "second": const DataUpdateCheckResult.failed(error: unknown, canRetry: false),
      },
    );
    await container.read(batchDataUpdateControllerProvider.notifier).check();
    final state = container.read(batchDataUpdateControllerProvider) as BatchDataUpdateStatusFailed;
    expect(state.error, same(unknown));
    expect(state.canRetry, isTrue);
  });

  test("batch check retains available updates alongside failed checks", () async {
    when(() => service.checkAllCheckouts()).thenAnswer(
      (_) async => {
        "available": const DataUpdateCheckResult.available(
          currentGenerationHash: "old",
          newGenerationHash: "new",
        ),
        "failed": const DataUpdateCheckResult.failed(error: unknown, canRetry: false),
      },
    );
    await container.read(batchDataUpdateControllerProvider.notifier).check();
    final state =
        container.read(batchDataUpdateControllerProvider) as BatchDataUpdateStatusAvailable;
    expect(state.newGenerationHashes, {"available": "new"});
  });

  test("checkout apply preserves app-update metadata", () async {
    when(
      () => service.applyCheckoutUpdate("checkout", onProgress: any(named: "onProgress")),
    ).thenAnswer((_) async => const Left(RepoFailure(error: unknown, requiresAppUpdate: true)));
    final provider = checkoutUpdateControllerProvider("checkout");
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.notifier).apply();
    final state = container.read(provider) as DataUpdateStatusFailed;
    expect(state.error, same(unknown));
    expect(state.canRetry, isFalse);
    expect(state.requiresAppUpdate, isTrue);
    expect(repo.initializations, 0);
  });

  test("checkout cancellation restores the preceding status", () async {
    when(
      () => service.applyCheckoutUpdate("checkout", onProgress: any(named: "onProgress")),
    ).thenAnswer((_) async => const Left(RepoFailure(error: unknown, cancelled: true)));
    final provider = checkoutUpdateControllerProvider("checkout");
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final previous = container.read(provider);
    await container.read(provider.notifier).apply();
    expect(container.read(provider), same(previous));
  });

  test("all-failed batch retains identity, retryability and app-update control", () async {
    when(() => service.applyAllCheckouts(onProgress: any(named: "onProgress"))).thenAnswer(
      (_) async => const BatchUpdateResult(
        successes: [],
        failures: {
          "first": RepoFailure(error: unknown, requiresAppUpdate: true),
          "second": RepoFailure(error: RepoErrors.checkoutUpdateDownloadFailed, canRetry: true),
        },
        skipped: [],
      ),
    );
    await container.read(batchDataUpdateControllerProvider.notifier).apply();
    final state = container.read(batchDataUpdateControllerProvider) as BatchDataUpdateStatusFailed;
    expect(state.error, same(unknown));
    expect(state.canRetry, isTrue);
    expect(state.requiresAppUpdate, isTrue);
    expect(repo.initializations, 1);
  });

  test("batch cancellation restores the preceding status", () async {
    when(() => service.applyAllCheckouts(onProgress: any(named: "onProgress"))).thenAnswer(
      (_) async => const BatchUpdateResult(
        successes: [],
        failures: {"checkout": RepoFailure(error: unknown, cancelled: true)},
        skipped: [],
      ),
    );
    final previous = container.read(batchDataUpdateControllerProvider);
    await container.read(batchDataUpdateControllerProvider.notifier).apply();
    expect(container.read(batchDataUpdateControllerProvider), same(previous));
  });

  test("partial batch success keeps every per-checkout failure", () async {
    const result = BatchUpdateResult(
      successes: ["installed"],
      failures: {"failed": RepoFailure(error: unknown, requiresAppUpdate: true)},
      skipped: ["unchanged"],
    );
    when(
      () => service.applyAllCheckouts(onProgress: any(named: "onProgress")),
    ).thenAnswer((_) async => result);
    await container.read(batchDataUpdateControllerProvider.notifier).apply();
    final state = container.read(batchDataUpdateControllerProvider) as BatchDataUpdateStatusApplied;
    expect(state.result, same(result));
    expect(repo.initializations, 1);
  });

  test("unexpected check exceptions become registered errors", () async {
    when(() => service.checkAllCheckouts()).thenThrow(StateError("private diagnostic"));
    await container.read(batchDataUpdateControllerProvider.notifier).check();
    final state = container.read(batchDataUpdateControllerProvider) as BatchDataUpdateStatusFailed;
    expect(state.error.id, ErrorIds.unexpected);
    expect(state.canRetry, isTrue);
  });

  test("initialization preserves a structured repository failure", () async {
    final store = MockBlobStore();
    when(store.init).thenThrow(const RepoFailure(error: unknown));
    final lifecycle = ProviderContainer(
      overrides: [
        repoServiceProvider.overrideWithValue(MockRepoService()),
        repoBlobStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(lifecycle.dispose);
    await lifecycle.read(repoStateProvider.notifier).initialize();
    final state = lifecycle.read(repoStateProvider) as RepoStateError;
    expect(state.error.error, same(unknown));
    expect(state.error.canRetry, isFalse);
  });

  test("initialization logs unexpected storage failures and uses the registered origin", () async {
    final store = MockBlobStore();
    when(store.init).thenThrow(StateError("private storage diagnostic"));
    final lifecycle = ProviderContainer(
      overrides: [
        repoServiceProvider.overrideWithValue(MockRepoService()),
        repoBlobStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(lifecycle.dispose);
    await lifecycle.read(repoStateProvider.notifier).initialize();
    final state = lifecycle.read(repoStateProvider) as RepoStateError;
    expect(state.error.error.id, ErrorIds.repositoryInitializationFailed);
    expect(state.error.canRetry, isTrue);
  });
}
