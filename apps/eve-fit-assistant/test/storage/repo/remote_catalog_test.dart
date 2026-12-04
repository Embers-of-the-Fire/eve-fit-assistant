@TestOn("vm")
library;

import "dart:io";

import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/config/paths.dart" show PathProvider;
import "package:eve_fit_assistant/features/remote_content/cache_manager.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  setUpAll(() {
    final directory = Directory.systemTemp.createTempSync("efa_catalog_log_");
    GlobalLogger.init(directory.path, enableDebugLog: false);
  });

  late Dio dio;
  late RemoteCatalogService catalog;

  setUp(() {
    dio = Dio();
    catalog = RemoteCatalogService(dio: dio, originUrl: "https://user:secret@example.test/private");
  });
  setUpAll(() async {
    final directory = Directory.systemTemp.createTempSync("efa_catalog_cache_");
    PathProvider.cachesPath = directory.path;
    await RemoteCache.init();
  });
  tearDown(() => dio.close());

  void reject(DioExceptionType type, {int? status, Object? payload}) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.reject(
          DioException(
            requestOptions: options,
            type: type,
            message: "secret raw diagnostic",
            response: status == null
                ? null
                : Response<Object?>(requestOptions: options, statusCode: status, data: payload),
          ),
        ),
      ),
    );
  }

  Future<CatalogError> failure() async => (await catalog.fetchChannelRegistry()).match(
    (error) => error,
    (_) => throw StateError("Expected failure"),
  );

  test("actual connection failure is network unavailable and retryable", () async {
    reject(DioExceptionType.connectionError);
    final error = await failure();
    expect(error.error.id, ErrorIds.networkUnavailable);
    expect(error.retryable, isTrue);
    expect(error.cancelled, isFalse);
    expect(error.message, isNot(contains("secret")));
  });

  test("HTTP failures retain status separately from network failures", () async {
    reject(DioExceptionType.badResponse, status: 503);
    final error = await failure();
    expect(error.error.id, ErrorIds.catalogHttpError);
    expect(error.error.attributes["status_code"], 503);
    expect(error.retryable, isTrue);
    expect(error.error.attributes["path"].toString(), isNot(contains("secret")));
    expect(error.error.attributes["path"], "channels/heads/channels.json");
  });

  test("not found is an explicit nonretryable catalog failure", () async {
    reject(DioExceptionType.badResponse, status: 404);
    final error = await failure();
    expect(error, isA<CatalogNotFoundError>());
    expect(error.error.id, ErrorIds.catalogNotFound);
    expect(error.retryable, isFalse);
  });

  test("cancellation is explicit and cannot be retried automatically", () async {
    reject(DioExceptionType.cancel);
    final error = await failure();
    expect(error.cancelled, isTrue);
    expect(error.retryable, isFalse);
    expect(error.error.id, ErrorIds.unexpected);
  });

  test("unknown upstream numeric identities are preserved", () async {
    reject(
      DioExceptionType.badResponse,
      status: 409,
      payload: const ErrorInfo(id: 4294967295, tag: "future.catalog.failure").toEnvelope(),
    );
    final error = await failure();
    expect(error.error.id, 4294967295);
    expect(error.retryable, isFalse);
  });

  for (final body in [
    "",
    "[]",
    '{"schemaVersion":"invalid"}',
    '{"schemaVersion":1,"channels":[]}',
  ]) {
    test("invalid JSON/schema returns registered schema error for $body", () async {
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) =>
              handler.resolve(Response<String>(requestOptions: options, data: body)),
        ),
      );
      final error = await failure();
      expect(error.error.id, ErrorIds.catalogSchemaError);
      expect(error.retryable, isFalse);
    });
  }

  test("unexpected Dio failures use the unexpected identity", () async {
    reject(DioExceptionType.unknown);
    final error = await failure();
    expect(error.error.id, ErrorIds.unexpected);
    expect(error.retryable, isFalse);
  });

  test("byte fetches retain three transport attempts", () async {
    var attempts = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          attempts++;
          handler.reject(
            DioException(requestOptions: options, type: DioExceptionType.connectionTimeout),
          );
        },
      ),
    );
    final result = await catalog.fetchServerIndex("generation");
    final error = result.getLeft().toNullable()!;
    expect(attempts, 3);
    expect(error.error.id, ErrorIds.networkUnavailable);
    expect(error.retryable, isTrue);
  });

  test("byte fetches do not retry a missing resource", () async {
    var attempts = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          attempts++;
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response<Object?>(requestOptions: options, statusCode: 404),
            ),
          );
        },
      ),
    );
    final result = await catalog.fetchServerIndex("generation");
    expect(attempts, 1);
    expect(result.getLeft().toNullable()!.retryable, isFalse);
  });
}
