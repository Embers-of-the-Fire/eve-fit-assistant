import "package:dio/dio.dart";
import "package:dio_cache_interceptor/dio_cache_interceptor.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/esi/rate_limit.dart";
import "package:eve_fit_assistant/features/esi/server.dart";
import "package:eve_fit_assistant/features/remote_content/cache_manager.dart";
import "package:eve_fit_assistant/features/remote_content/dio_factory.dart";
import "package:eve_fit_assistant/utils/riverpod.dart";
import "package:flutter/foundation.dart" show debugPrint, kIsWeb;
import "package:riverpod_annotation/riverpod_annotation.dart";

part "client.g.dart";

@riverpodSingleton
EsiClient esiClient(Ref ref, EsiServer server) {
  final client = EsiClient(server);
  ref.onDispose(client.dispose);
  return client;
}

enum EsiFailure implements Exception { network, http, rateLimited, invalidResponse }

typedef EsiResponse<T> = ({T data, bool stale, int pages});

/// Shared transport for public, cacheable ESI reads. Feature code owns
/// decoding individual records and presenting errors to the user.
class EsiClient {
  EsiClient(this.server, {HttpClientAdapter? adapter, CacheOptions? cache})
    : _dio = createRemoteDio(useCache: false, extraHeaders: server.headers) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
    if (!kIsWeb) {
      final agent = _dio.options.headers["User-Agent"];
      _dio.options.headers["User-Agent"] =
          "$agent (+https://github.com/Embers-of-the-Fire/eve-fit-assistant)";
    }
    final options = cache ?? RemoteCache.options;
    _dio.interceptors.addAll([
      // Observe real responses before a 304 or network error is replaced
      // with a cached response. Never replay old rate headers on cache hits.
      InterceptorsWrapper(
        onResponse: (response, handler) {
          if (response.extra[extraFromNetworkKey] != false) _observe(response);
          handler.next(response);
        },
        onError: (error, handler) {
          final response = error.response;
          if (response == null) {
            error.requestOptions.extra[_offline] = true;
          } else {
            _observe(response);
          }
          handler.next(error);
        },
      ),
      DioCacheInterceptor(
        options: options.copyWith(
          store: _BestEffortCacheStore(options.store!),
          policy: CachePolicy.request,
          hitCacheOnNetworkFailure: true,
        ),
      ),
      // A fresh cache hit needs no ESI budget.
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_limits.retryAt(options.uri.path, DateTime.now()) != null) {
            handler.reject(DioException(requestOptions: options, error: EsiFailure.rateLimited));
            return;
          }
          handler.next(options);
        },
      ),
    ]);
  }

  static const _offline = "esiOffline";
  final EsiServer server;
  final Dio _dio;
  final _limits = EsiRateLimit();

  void _observe(Response<dynamic> response) => _limits.observe(
    response.requestOptions.uri.path,
    response.statusCode,
    response.headers,
    DateTime.now(),
  );

  Future<EsiResponse<T>> get<T extends Object>(
    String path, {
    Map<String, String> query = const {},
  }) async {
    try {
      final response = await _dio.getUri<dynamic>(server.uri(path, query));
      final data = response.data;
      final pages = int.tryParse(response.headers.value("x-pages") ?? "1");
      if (data is! T || pages == null || pages < 1) throw EsiFailure.invalidResponse;
      return (data: data, pages: pages, stale: response.requestOptions.extra[_offline] == true);
    } on DioException catch (error) {
      if (error.error == EsiFailure.rateLimited ||
          error.response?.statusCode == 420 ||
          error.response?.statusCode == 429) {
        throw EsiFailure.rateLimited;
      }
      if (error.error is FormatException) throw EsiFailure.invalidResponse;
      throw error.response == null ? EsiFailure.network : EsiFailure.http;
    }
  }

  void dispose() => _dio.close();
}

/// DioCacheInterceptor rejects the live response if the store throws during set.
class _BestEffortCacheStore extends CacheStore {
  _BestEffortCacheStore(this._store);

  final CacheStore _store;

  @override
  Future<void> set(CacheResponse response) async {
    try {
      await _store.set(response);
    } catch (error, stackTrace) {
      final message = "ESI cache write failed: $error";
      try {
        warning(message, stackTrace: stackTrace);
      } catch (_) {
        // The file logger may itself be unavailable.
        debugPrint(message);
      }
    }
  }

  @override
  Future<bool> exists(String key) => _store.exists(key);

  @override
  Future<CacheResponse?> get(String key) => _store.get(key);

  @override
  Future<List<CacheResponse>> getFromPath(
    RegExp pathPattern, {
    Map<String, String?>? queryParams,
  }) => _store.getFromPath(pathPattern, queryParams: queryParams);

  @override
  Future<void> delete(String key, {bool staleOnly = false}) =>
      _store.delete(key, staleOnly: staleOnly);

  @override
  Future<void> deleteFromPath(RegExp pathPattern, {Map<String, String?>? queryParams}) =>
      _store.deleteFromPath(pathPattern, queryParams: queryParams);

  @override
  Future<void> clean({
    CachePriority priorityOrBelow = CachePriority.high,
    bool staleOnly = false,
  }) => _store.clean(priorityOrBelow: priorityOrBelow, staleOnly: staleOnly);

  @override
  Future<void> close() => _store.close();
}
