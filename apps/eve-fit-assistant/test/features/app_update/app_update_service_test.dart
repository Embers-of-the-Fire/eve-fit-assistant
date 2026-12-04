@TestOn("vm")
library;

import "dart:async";
import "dart:io";

import "package:crypto/crypto.dart";
import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_proto/release_index.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/features/app_update/app_update_service.dart";
import "package:eve_fit_assistant/storage/repo/hash.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mocktail/mocktail.dart";

class _MockRemoteCatalogService extends Mock implements RemoteCatalogService {}

class _FakeAppUpdatePlatform extends AppUpdatePlatform {
  List<String> abis = <String>[];
  bool canInstall = false;
  String? lastOpenedSettings;
  String? lastInstalledPath;
  bool failAbi = false;
  bool failInstall = false;
  bool failSettings = false;

  @override
  Future<List<String>> getSupportedAbis() async {
    if (failAbi) throw StateError("private device diagnostic");
    return abis;
  }

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<void> openInstallPermissionSettings() async {
    if (failSettings) {
      throw PlatformException(code: "SETTINGS_UNAVAILABLE", message: "private details");
    }
    lastOpenedSettings = "opened";
  }

  @override
  Future<void> installApk(String apkPath) async {
    if (failInstall) throw PlatformException(code: "INSTALL_FAILED", message: "private details");
    lastInstalledPath = apkPath;
  }
}

class _ChunkedFakeAdapter implements HttpClientAdapter {
  _ChunkedFakeAdapter(this.data, {this.chunkSize = 16, this.statusCode = 200});

  final Uint8List data;
  final int chunkSize;
  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final controller = StreamController<Uint8List>.broadcast();
    var offset = 0;
    Timer.periodic(const Duration(milliseconds: 1), (timer) {
      if (offset >= data.length) {
        timer.cancel();
        unawaited(controller.close());
        return;
      }
      final end = (offset + chunkSize).clamp(0, data.length);
      controller.add(data.sublist(offset, end));
      offset = end;
    });
    return ResponseBody(
      controller.stream,
      statusCode,
      headers: {
        Headers.contentLengthHeader: [data.length.toString()],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Honors a `Range: bytes=<start>-` request header with a 206 partial
/// response; without one returns the full body with 200.
class _RangeFakeAdapter implements HttpClientAdapter {
  _RangeFakeAdapter(this.data);

  final Uint8List data;
  String? seenRange;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final range = options.headers["Range"];
    seenRange = range is String ? range : null;
    if (seenRange != null) {
      final start = int.parse(seenRange!.replaceAll("bytes=", "").replaceAll("-", ""));
      final remaining = data.sublist(start);
      return ResponseBody(
        Stream.value(remaining),
        206,
        headers: {
          Headers.contentLengthHeader: [remaining.length.toString()],
          "content-range": ["bytes $start-${data.length - 1}/${data.length}"],
        },
      );
    }
    return ResponseBody(
      Stream.value(data),
      200,
      headers: {
        Headers.contentLengthHeader: [data.length.toString()],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Always answers 206 with a `Content-Range` start that does not match the
/// requested offset, forcing the service to restart without a Range header.
class _MismatchedRangeFakeAdapter implements HttpClientAdapter {
  _MismatchedRangeFakeAdapter(this.data);

  final Uint8List data;
  final List<String?> seenRanges = <String?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final range = options.headers["Range"];
    final rangeHeader = range is String ? range : null;
    seenRanges.add(rangeHeader);
    if (rangeHeader != null) {
      final remaining = data.sublist(128);
      return ResponseBody(
        Stream.value(remaining),
        206,
        headers: {
          Headers.contentLengthHeader: [remaining.length.toString()],
          "content-range": ["bytes 128-${data.length - 1}/${data.length}"],
        },
      );
    }
    return ResponseBody(
      Stream.value(data),
      200,
      headers: {
        Headers.contentLengthHeader: [data.length.toString()],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Emits a single chunk and then hangs until the cancel future completes,
/// simulating an interrupted transfer.
class _HangingFakeAdapter implements HttpClientAdapter {
  _HangingFakeAdapter(this.data, {this.onFirstChunk});

  final Uint8List data;
  final void Function()? onFirstChunk;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final controller = StreamController<Uint8List>();
    Timer(const Duration(milliseconds: 1), () {
      controller.add(data.sublist(0, 16));
      onFirstChunk?.call();
    });
    unawaited(
      cancelFuture?.then((_) {
        controller.addError(DioException(requestOptions: options, type: DioExceptionType.cancel));
        unawaited(controller.close());
      }),
    );
    return ResponseBody(
      controller.stream,
      200,
      headers: {
        Headers.contentLengthHeader: [data.length.toString()],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _MockRemoteCatalogService remoteCatalog;
  late _FakeAppUpdatePlatform platform;
  late String tempDir;

  setUpAll(() {
    final logDir = Directory.systemTemp.createTempSync("efa_app_update_service_test_log_");
    GlobalLogger.init(logDir.path, enableDebugLog: false);
  });

  setUp(() {
    remoteCatalog = _MockRemoteCatalogService();
    platform = _FakeAppUpdatePlatform();
    tempDir = Directory.systemTemp.createTempSync("efa_app_update_service_test_").path;
    PathProvider.documentsPath = tempDir;
    PathProvider.cachesPath = tempDir;
  });

  tearDown(() {
    final dir = Directory(tempDir);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  AppUpdateService createService({Dio Function()? dioFactory}) => AppUpdateService(
    remoteCatalogService: remoteCatalog,
    platform: platform,
    dioFactory: dioFactory ?? _createTestDio,
  );

  AndroidArtifacts createArtifacts({
    String? arm64Hash,
    int? arm64Size,
    String? generalHash,
    int? generalSize,
  }) {
    final aa = AndroidArtifacts();
    if (generalHash != null) {
      aa.general = AndroidArtifactVariant(
        identifier: "release://1.0.0/android/general",
        contentHash: generalHash,
        size: Int64(generalSize ?? 0),
      );
    }
    if (arm64Hash != null) {
      aa.arm64 = AndroidArtifactVariant(
        identifier: "release://1.0.0/android/arm64",
        contentHash: arm64Hash,
        size: Int64(arm64Size ?? 0),
      );
    }
    return aa;
  }

  test("resolveArtifact picks arm64 when ABI matches", () async {
    platform.abis = <String>["arm64-v8a"];
    final artifacts = createArtifacts(arm64Hash: "aa" * 32, arm64Size: 100);

    final result = await createService().resolveArtifact(artifacts);

    expect(result.isRight(), isTrue);
    final artifact = result.getRight().toNullable()!;
    expect(artifact.variant, "arm64");
  });

  test("resolveArtifact falls back to general when ABI does not match", () async {
    platform.abis = <String>["x86_64"];
    final artifacts = createArtifacts(
      generalHash: "bb" * 32,
      generalSize: 100,
      arm64Hash: "aa" * 32,
      arm64Size: 100,
    );

    final result = await createService().resolveArtifact(artifacts);

    expect(result.isRight(), isTrue);
    final artifact = result.getRight().toNullable()!;
    expect(artifact.variant, "general");
  });

  test("resolveArtifact returns error when no artifact available", () async {
    platform.abis = <String>[];
    final artifacts = AndroidArtifacts();

    final result = await createService().resolveArtifact(artifacts);

    expect(result.isLeft(), isTrue);
  });

  test("downloadArtifact writes file and verifies hash", () async {
    final apkData = Uint8List.fromList(List<int>.generate(1024, (index) => index % 256));
    final contentHash = sha256.convert(apkData).toString();
    const identifier = "release://1.0.0/android/general";
    final artifact = AppUpdateArtifact(
      variant: "general",
      identifier: identifier,
      contentHash: contentHash,
      size: apkData.length,
    );

    final tempApkFile = File("$tempDir/remote.apk")..writeAsBytesSync(apkData);

    final identHash = RepoHash.hashIdent(identifier);
    when(
      () => remoteCatalog.blobUri(identHash, contentHash),
    ).thenReturn(Uri.parse("http://localhost:0/${tempApkFile.path}"));

    Dio createDio() => Dio()..httpClientAdapter = _ChunkedFakeAdapter(apkData, chunkSize: 64);

    final progressEvents = <(int received, int total)>[];
    final result = await createService(dioFactory: createDio).downloadArtifact(
      artifact,
      onProgress: (received, total) => progressEvents.add((received, total)),
    );

    if (result.isLeft()) {
      fail("download failed: ${result.getLeft().toNullable()}");
    }
    final apkPath = result.getRight().toNullable()!;
    expect(File(apkPath).existsSync(), isTrue);
    expect(File(apkPath).lengthSync(), apkData.length);
    expect(progressEvents, isNotEmpty);
    final last = progressEvents.last;
    expect(last.$1, apkData.length);
    expect(last.$2, apkData.length);
  });

  test("downloadArtifact emits progress ending at full size", () async {
    final apkData = Uint8List.fromList(List<int>.generate(100, (index) => index % 256));
    final contentHash = sha256.convert(apkData).toString();
    const identifier = "release://1.0.0/android/general";
    final artifact = AppUpdateArtifact(
      variant: "general",
      identifier: identifier,
      contentHash: contentHash,
      size: apkData.length,
    );

    final tempApkFile = File("$tempDir/remote.apk")..writeAsBytesSync(apkData);

    final identHash = RepoHash.hashIdent(artifact.identifier);
    when(
      () => remoteCatalog.blobUri(identHash, artifact.contentHash),
    ).thenReturn(Uri.parse("http://localhost:0/${tempApkFile.path}"));

    Dio createDio() => Dio()..httpClientAdapter = _ChunkedFakeAdapter(apkData);

    final progressEvents = <(int received, int total)>[];
    final result = await createService(dioFactory: createDio).downloadArtifact(
      artifact,
      onProgress: (received, total) => progressEvents.add((received, total)),
    );

    if (result.isLeft()) {
      fail("download failed: ${result.getLeft().toNullable()}");
    }
    final apkPath = result.getRight().toNullable()!;
    expect(File(apkPath).existsSync(), isTrue);
    expect(File(apkPath).lengthSync(), apkData.length);
    expect(progressEvents, isNotEmpty);
    final last = progressEvents.last;
    expect(last.$1, apkData.length);
    expect(last.$2, apkData.length);
  });

  test("install succeeds when permission granted", () async {
    platform.canInstall = true;

    final result = await createService().install("/tmp/test.apk");

    expect(result.isRight(), isTrue);
    expect(platform.lastInstalledPath, "/tmp/test.apk");
  });

  test("install fails when permission denied", () async {
    platform.canInstall = false;

    final result = await createService().install("/tmp/test.apk");

    expect(result.isLeft(), isTrue);
    expect(platform.lastInstalledPath, isNull);
  });

  test("resolveDownloadUri returns blob URI for matching ABI", () async {
    platform.abis = <String>["arm64-v8a"];
    final artifacts = createArtifacts(arm64Hash: "aa" * 32, arm64Size: 100);
    final identHash = RepoHash.hashIdent("release://1.0.0/android/arm64");
    final expected = Uri.parse("https://example.com/blobs/$identHash/${"aa" * 32}");
    when(() => remoteCatalog.blobUri(identHash, "aa" * 32)).thenReturn(expected);

    final uri = await createService().resolveDownloadUri(artifacts);

    expect(uri.toNullable(), expected);
  });

  test("resolveDownloadUri falls back to general artifact", () async {
    platform.abis = <String>["x86_64"];
    final artifacts = createArtifacts(generalHash: "bb" * 32, generalSize: 100);
    final identHash = RepoHash.hashIdent("release://1.0.0/android/general");
    final expected = Uri.parse("https://example.com/blobs/$identHash/${"bb" * 32}");
    when(() => remoteCatalog.blobUri(identHash, "bb" * 32)).thenReturn(expected);

    final uri = await createService().resolveDownloadUri(artifacts);

    expect(uri.toNullable(), expected);
  });

  test("resolveDownloadUri returns registered error when no artifact available", () async {
    platform.abis = <String>[];

    final uri = await createService().resolveDownloadUri(AndroidArtifacts());

    expect(uri.getLeft().toNullable()!.id, ErrorIds.appUpdateNoArtifact);
  });

  test("clearCache removes update files", () async {
    final updatesDir = Directory("$tempDir/resources/updates")..createSync(recursive: true);
    final file = File("${updatesDir.path}/test.apk")..writeAsStringSync("test");

    createService().clearCache();

    expect(file.existsSync(), isFalse);
  });

  test("downloadArtifact resumes a partial download with a Range request", () async {
    final apkData = Uint8List.fromList(List<int>.generate(1024, (index) => index % 256));
    final contentHash = sha256.convert(apkData).toString();
    const identifier = "release://1.0.0/android/general";
    final artifact = AppUpdateArtifact(
      variant: "general",
      identifier: identifier,
      contentHash: contentHash,
      size: apkData.length,
    );

    final updatesDir = Directory("$tempDir/resources/updates")..createSync(recursive: true);
    final partPath = "${updatesDir.path}/update-$contentHash.apk.part";
    File(partPath).writeAsBytesSync(apkData.sublist(0, 512));

    final identHash = RepoHash.hashIdent(identifier);
    when(
      () => remoteCatalog.blobUri(identHash, contentHash),
    ).thenReturn(Uri.parse("http://localhost:0/artifact"));

    final adapter = _RangeFakeAdapter(apkData);
    Dio createDio() => Dio()..httpClientAdapter = adapter;

    final progressEvents = <(int received, int total)>[];
    final result = await createService(dioFactory: createDio).downloadArtifact(
      artifact,
      onProgress: (received, total) => progressEvents.add((received, total)),
    );

    if (result.isLeft()) {
      fail("download failed: ${result.getLeft().toNullable()}");
    }
    expect(adapter.seenRange, "bytes=512-");
    final apkPath = result.getRight().toNullable()!;
    expect(File(apkPath).lengthSync(), apkData.length);
    expect(File(partPath).existsSync(), isFalse);
    // Progress starts at the resumed offset and ends at the full size.
    expect(progressEvents.first.$1, 512);
    expect(progressEvents.last.$1, apkData.length);
  });

  test("downloadArtifact restarts when Content-Range does not match the resume offset", () async {
    final apkData = Uint8List.fromList(List<int>.generate(1024, (index) => index % 256));
    final contentHash = sha256.convert(apkData).toString();
    const identifier = "release://1.0.0/android/general";
    final artifact = AppUpdateArtifact(
      variant: "general",
      identifier: identifier,
      contentHash: contentHash,
      size: apkData.length,
    );

    final updatesDir = Directory("$tempDir/resources/updates")..createSync(recursive: true);
    final partPath = "${updatesDir.path}/update-$contentHash.apk.part";
    File(partPath).writeAsBytesSync(apkData.sublist(0, 512));

    final identHash = RepoHash.hashIdent(identifier);
    when(
      () => remoteCatalog.blobUri(identHash, contentHash),
    ).thenReturn(Uri.parse("http://localhost:0/artifact"));

    final adapter = _MismatchedRangeFakeAdapter(apkData);
    Dio createDio() => Dio()..httpClientAdapter = adapter;

    final result = await createService(dioFactory: createDio).downloadArtifact(artifact);

    if (result.isLeft()) {
      fail("download failed: ${result.getLeft().toNullable()}");
    }
    expect(adapter.seenRanges, <String?>["bytes=512-", null]);
    final apkPath = result.getRight().toNullable()!;
    expect(File(apkPath).lengthSync(), apkData.length);
  });

  test("downloadArtifact cancellation keeps the partial file for later resume", () async {
    final apkData = Uint8List.fromList(List<int>.generate(1024, (index) => index % 256));
    final contentHash = sha256.convert(apkData).toString();
    const identifier = "release://1.0.0/android/general";
    final artifact = AppUpdateArtifact(
      variant: "general",
      identifier: identifier,
      contentHash: contentHash,
      size: apkData.length,
    );

    final identHash = RepoHash.hashIdent(identifier);
    when(
      () => remoteCatalog.blobUri(identHash, contentHash),
    ).thenReturn(Uri.parse("http://localhost:0/artifact"));

    final cancelToken = CancelToken();
    final adapter = _HangingFakeAdapter(apkData, onFirstChunk: cancelToken.cancel);
    Dio createDio() => Dio()..httpClientAdapter = adapter;

    final result = await createService(
      dioFactory: createDio,
    ).downloadArtifact(artifact, cancelToken: cancelToken);

    expect(result.isLeft(), isTrue);
    expect(result.getLeft().toNullable(), isA<AppUpdateCancelled>());

    final partFile = File("$tempDir/resources/updates/update-$contentHash.apk.part");
    expect(partFile.existsSync(), isTrue);
    expect(partFile.lengthSync(), 16);
    expect(File("$tempDir/resources/updates/update-$contentHash.apk").existsSync(), isFalse);
  });

  test("ABI detection unexpected failure uses 1000 without private diagnostics", () async {
    platform.failAbi = true;
    final result = await createService().resolveArtifact(AndroidArtifacts());
    final info = result.getLeft().toNullable()!;
    expect(info.id, ErrorIds.unexpected);
    expect(info.attributes, isEmpty);
    expect(formatInlineError(info), isNot(contains("private")));
  });

  test("missing artifact and hash mismatch have distinct registered identities", () async {
    final service = createService();
    final missing = await service.verifyArtifact("$tempDir/missing.apk", "aa" * 32);
    expect(missing.getLeft().toNullable()!.id, ErrorIds.appUpdateArtifactMissing);
    final path = "$tempDir/corrupt.apk";
    File(path).writeAsBytesSync([1, 2, 3]);
    final mismatch = await service.verifyArtifact(path, "aa" * 32);
    final info = mismatch.getLeft().toNullable()!;
    expect(info.id, ErrorIds.appUpdateVerificationFailed);
    expect(info.attributes["expected_hash"], "aa" * 32);
    expect(info.attributes["actual_hash"], sha256.convert([1, 2, 3]).toString());
    expect(formatInlineError(info, locale: "zh"), contains("[E23006]"));
  });

  test("install permission, installer and settings failures retain their origins", () async {
    final service = createService();
    final denied = await service.install("/tmp/update.apk");
    expect(denied.getLeft().toNullable()!.id, ErrorIds.appUpdateInstallPermission);
    platform
      ..canInstall = true
      ..failInstall = true;
    final install = await service.install("/tmp/update.apk");
    final info = install.getLeft().toNullable()!;
    expect(info.id, ErrorIds.appUpdateInstallFailed);
    expect(info.attributes, {"code": "INSTALL_FAILED"});
    platform.failSettings = true;
    final settings = await service.openInstallPermissionSettings();
    expect(settings.getLeft().toNullable()!.id, ErrorIds.appUpdateOpenSettingsFailed);
    expect(formatInlineError(info), isNot(contains("private")));
  });

  test("HTTP refusal, incomplete transfer and integrity failure have distinct IDs", () async {
    final data = Uint8List.fromList([1, 2, 3]);
    final artifact = AppUpdateArtifact(
      variant: "general",
      identifier: "release://test",
      contentHash: "aa" * 32,
      size: 4,
    );
    when(
      () => remoteCatalog.blobUri(any(), any()),
    ).thenReturn(Uri.parse("https://example.com/apk"));
    final refused = await createService(
      dioFactory: () => Dio()..httpClientAdapter = _ChunkedFakeAdapter(data, statusCode: 404),
    ).downloadArtifact(artifact);
    expect(
      (refused.getLeft().toNullable()! as AppUpdateFailure).info.id,
      ErrorIds.appUpdateDownloadFailed,
    );
    final incomplete = await createService(
      dioFactory: () => Dio()..httpClientAdapter = _ChunkedFakeAdapter(data),
    ).downloadArtifact(artifact);
    final info = (incomplete.getLeft().toNullable()! as AppUpdateFailure).info;
    expect(info.id, ErrorIds.appUpdateDownloadIncomplete);
    expect(info.attributes, {"expected_bytes": 4, "received_bytes": 3});
    final matchingSize = AppUpdateArtifact(
      variant: artifact.variant,
      identifier: artifact.identifier,
      contentHash: artifact.contentHash,
      size: 3,
    );
    final mismatch = await createService(
      dioFactory: () => Dio()..httpClientAdapter = _ChunkedFakeAdapter(data),
    ).downloadArtifact(matchingSize);
    expect(
      (mismatch.getLeft().toNullable()! as AppUpdateFailure).info.id,
      ErrorIds.appUpdateVerificationFailed,
    );
  });

  test("unreachable transport uses common network error 1001", () async {
    const artifact = AppUpdateArtifact(
      variant: "general",
      identifier: "release://test",
      contentHash: "aa",
      size: 3,
    );
    when(
      () => remoteCatalog.blobUri(any(), any()),
    ).thenReturn(Uri.parse("https://example.com/apk"));
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(requestOptions: options, type: DioExceptionType.connectionError),
            );
          },
        ),
      );
    final result = await createService(dioFactory: () => dio).downloadArtifact(artifact);
    final info = (result.getLeft().toNullable()! as AppUpdateFailure).info;
    expect(info.id, ErrorIds.networkUnavailable);
    expect(info.attributes, isEmpty);
    expect(formatInlineError(info), isNot(contains("private")));
  });

  test("unknown transport exceptions do not imply a network-unavailable error", () async {
    const artifact = AppUpdateArtifact(
      variant: "general",
      identifier: "release://test",
      contentHash: "aa",
      size: 3,
    );
    when(
      () => remoteCatalog.blobUri(any(), any()),
    ).thenReturn(Uri.parse("https://example.com/apk"));
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.reject(
              DioException(requestOptions: options, error: StateError("private diagnostic")),
            );
          },
        ),
      );
    final result = await createService(dioFactory: () => dio).downloadArtifact(artifact);
    final info = (result.getLeft().toNullable()! as AppUpdateFailure).info;
    expect(info.id, ErrorIds.unexpected);
    expect(formatInlineError(info), isNot(contains("private")));
  });

  test("download cache write failure has origin 23005", () async {
    File("$tempDir/resources").writeAsStringSync("blocks cache directory");
    const artifact = AppUpdateArtifact(
      variant: "general",
      identifier: "release://test",
      contentHash: "aa",
      size: 3,
    );
    final result = await createService().downloadArtifact(artifact);
    final info = (result.getLeft().toNullable()! as AppUpdateFailure).info;
    expect(info.id, ErrorIds.appUpdateDownloadStorage);
    expect(info.attributes, isEmpty);
  });

  test("generated pipeline error content resolves in both locales", () {
    final info = Errors.appUpdateDownloadFailed(statusCode: 404);
    final en = resolveErrorContent(info);
    final zh = resolveErrorContent(info, locale: "zh");
    expect(en.isFallback, isFalse);
    expect(zh.isFallback, isFalse);
    expect(en.title, isNot(zh.title));
    expect(formatInlineError(info), startsWith("[E23003] "));
    expect(formatInlineError(info, locale: "zh"), startsWith("[E23003] "));
  });
}

Dio _createTestDio() => Dio(
  BaseOptions(
    connectTimeout: const Duration(seconds: 1),
    sendTimeout: const Duration(seconds: 1),
    receiveTimeout: const Duration(seconds: 1),
  ),
);
