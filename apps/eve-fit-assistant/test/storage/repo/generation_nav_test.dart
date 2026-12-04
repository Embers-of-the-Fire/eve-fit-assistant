@TestOn("vm")
library;

import "dart:typed_data";

import "package:efa_compat/io.dart" show Directory;
import "package:efa_error/efa_error.dart";
import "package:efa_proto/resource_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/channel.dart";
import "package:eve_fit_assistant/storage/repo/generation_nav.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:eve_fit_assistant/storage/repo/resource_resolution.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";
import "package:mocktail/mocktail.dart";

import "generation_nav_fixtures.dart";

void main() {
  setUpAll(() {
    final logDir = Directory.systemTemp.createTempSync("efa_generation_nav_test_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

  late MockRemoteCatalogService mockRemote;
  late GenerationNavigationService service;

  setUp(() {
    mockRemote = MockRemoteCatalogService();
    service = GenerationNavigationService(remoteCatalogService: mockRemote);
    stubGenerationCatalog(mockRemote, servers: {"serenity": "snap-a", "tranquility": "snap-b"});
  });

  Future<ServerSelectionData> fetchSelectionData() async {
    final result = await service.fetchServerSelectionData(
      channel: Channel.testing,
      channelName: fixtureChannelName,
      context: const ResourceResolutionContext(locale: "en"),
    );
    return result.match((e) => fail("fetchServerSelectionData failed: $e"), (d) => d);
  }

  test("splits per-server blob maps by resolution", () async {
    when(() => mockRemote.fetchResourceIndex("snap-a")).thenAnswer(
      (_) async => Right(
        resourceIndexBytes(
          formatVersion: 2,
          entries: [
            (
              resourceId: "resource://static/collection.pb2",
              contentHash: "aa" * 32,
              size: 10,
              policy: ResourceIndex_DownloadPolicy.FORCE,
            ),
            (
              resourceId: "resource://static/images/icons/1.png",
              contentHash: "bb" * 32,
              size: 20,
              policy: ResourceIndex_DownloadPolicy.NON_FORCE,
            ),
          ],
        ),
      ),
    );
    when(() => mockRemote.fetchResourceIndex("snap-b")).thenAnswer(
      (_) async => Right(
        resourceIndexBytes(
          formatVersion: 2,
          entries: [
            (
              resourceId: "resource://static/images/graphics/1.png",
              contentHash: "cc" * 32,
              size: 30,
              policy: ResourceIndex_DownloadPolicy.NON_FORCE,
            ),
          ],
        ),
      ),
    );

    final data = await fetchSelectionData();

    expect(data.blobsForServer["serenity"], {"aa" * 32: 10});
    expect(data.lazyBlobsForServer["serenity"], {"bb" * 32: 20});
    expect(data.blobsForServer["tranquility"], isEmpty);
    expect(data.lazyBlobsForServer["tranquility"], {"cc" * 32: 30});
  });

  test("pre-policy index entries resolve eager by default on native", () async {
    // R5 default: an unknown resource id is eager even in a pre-policy index.
    when(() => mockRemote.fetchResourceIndex(any())).thenAnswer(
      (_) async => Right(
        resourceIndexBytes(
          formatVersion: 1,
          entries: [
            (
              resourceId: "resource://static/collection.pb2",
              contentHash: "aa" * 32,
              size: 10,
              policy: ResourceIndex_DownloadPolicy.NON_FORCE,
            ),
          ],
        ),
      ),
    );

    final data = await fetchSelectionData();

    expect(data.blobsForServer["serenity"], {"aa" * 32: 10});
    expect(data.lazyBlobsForServer["serenity"], isEmpty);
    expect(data.servers, hasLength(2));
  });

  test("excluded entries are counted in neither map", () async {
    // With per-locale dbs present, R1 excludes the legacy combined db; only
    // the active locale's db counts as up-front bytes.
    when(() => mockRemote.fetchResourceIndex(any())).thenAnswer(
      (_) async => Right(
        resourceIndexBytes(
          formatVersion: 2,
          entries: [
            (
              resourceId: "resource://localization/localization.db",
              contentHash: "aa" * 32,
              size: 100,
              policy: ResourceIndex_DownloadPolicy.FORCE,
            ),
            (
              resourceId: "resource://localization/locales/en.db",
              contentHash: "bb" * 32,
              size: 20,
              policy: ResourceIndex_DownloadPolicy.NON_FORCE,
            ),
            (
              resourceId: "resource://localization/locales/zh.db",
              contentHash: "cc" * 32,
              size: 30,
              policy: ResourceIndex_DownloadPolicy.NON_FORCE,
            ),
          ],
        ),
      ),
    );

    final data = await fetchSelectionData();

    expect(data.blobsForServer["serenity"], {"bb" * 32: 20});
    expect(data.lazyBlobsForServer["serenity"], {"cc" * 32: 30});
  });

  test("servers whose resource index fetch fails are excluded", () async {
    when(
      () => mockRemote.fetchResourceIndex("snap-a"),
    ).thenAnswer((_) async => const Left(CatalogNetworkError(message: "boom")));
    when(
      () => mockRemote.fetchResourceIndex("snap-b"),
    ).thenAnswer((_) async => Right(resourceIndexBytes(formatVersion: 2, entries: [])));

    final data = await fetchSelectionData();

    expect(data.servers.map((s) => s.serverId).toList(), ["tranquility"]);
    expect(data.blobsForServer.containsKey("serenity"), isFalse);
    expect(data.snapshotHashForServer["serenity"], "snap-a");
    expect(data.failuresForServer["serenity"]!.error.id, ErrorIds.networkUnavailable);
    expect(data.failuresForServer["serenity"]!.retryable, isTrue);
  });

  test("fully blocked selection exposes unsupported index and update metadata", () async {
    when(
      () => mockRemote.fetchResourceIndex(any()),
    ).thenAnswer((_) async => Right(resourceIndexBytes(formatVersion: 99, entries: [])));
    final result = await service.fetchServerSelectionData(
      channel: Channel.testing,
      channelName: fixtureChannelName,
      context: const ResourceResolutionContext(locale: "en"),
    );
    final failure = result.getLeft().toNullable()!;
    expect(failure.error.id, ErrorIds.resourceIndexUnsupported);
    expect(failure.retryable, isFalse);
    expect(failure.requiresAppUpdate, isTrue);
  });

  test("malformed protobuf is a registered navigation failure", () async {
    when(
      () => mockRemote.fetchServerIndex(any()),
    ).thenAnswer((_) async => Right(Uint8List.fromList([255])));
    final result = await service.fetchServers(
      channel: Channel.testing,
      channelName: fixtureChannelName,
    );
    final failure = result.getLeft().toNullable()!;
    expect(failure.error.id, ErrorIds.generationNavigationSchema);
    expect(failure.retryable, isFalse);
  });

  test("navigation preserves unknown catalog identity and explicit retry metadata", () async {
    const unknown = ErrorInfo(id: 4294967295, tag: "future.catalog.failure");
    when(
      () => mockRemote.fetchHeadMeta(any()),
    ).thenAnswer((_) async => const Left(CatalogNetworkError(error: unknown, retryable: false)));
    final result = await service.fetchServers(
      channel: Channel.testing,
      channelName: fixtureChannelName,
    );
    final failure = result.getLeft().toNullable()!;
    expect(failure.error, same(unknown));
    expect(failure.retryable, isFalse);
  });
}
