import "dart:convert";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/remote_content/cache_manager.dart";
import "package:eve_fit_assistant/features/remote_content/dio_factory.dart";
import "package:eve_fit_assistant/storage/repo/models/channel_head_meta.dart";
import "package:eve_fit_assistant/storage/repo/models/channel_registry.dart";
import "package:eve_fit_assistant/storage/repo/models/snapshot_meta.dart";
import "package:flutter/foundation.dart" show kIsWeb;
import "package:fpdart/fpdart.dart";

/// Errors that may occur during remote catalog operations.
sealed class CatalogError implements Exception {
  const CatalogError({required this.error, required this.retryable, this.cancelled = false});

  final ErrorInfo error;
  final bool retryable;
  final bool cancelled;

  /// Compatibility for callers being migrated separately. Registry content is
  /// always the presentation source, including through this legacy accessor.
  String get message => formatInlineError(error);

  @override
  String toString() => error.toString();
}

class CatalogNetworkError extends CatalogError {
  const CatalogNetworkError({
    // Retained for existing callers. Raw text is no longer presentation data.
    // ignore: avoid_unused_constructor_parameters
    String? message,
    this.statusCode,
    super.error = const ErrorInfo(id: 1001, tag: "common.network.unavailable"),
    super.retryable = true,
    super.cancelled = false,
  });

  final int? statusCode;
}

class CatalogNotFoundError extends CatalogError {
  const CatalogNotFoundError({
    // Retained for existing callers. Raw text is no longer presentation data.
    // ignore: avoid_unused_constructor_parameters
    String? message,
    super.error = const ErrorInfo(id: 21001, tag: "catalog.not-found", attributes: {"path": ""}),
  }) : super(retryable: false);
}

class CatalogParseError extends CatalogError {
  const CatalogParseError({
    // Retained for existing callers. Raw text is no longer presentation data.
    // ignore: avoid_unused_constructor_parameters
    String? message,
    super.error = const ErrorInfo(id: 21003, tag: "catalog.schema-error", attributes: {"path": ""}),
  }) : super(retryable: false);
}

/// Fetches remote catalog data under `efa/v2/` with the shared HTTP cache.
///
/// All JSON metadata is cached and validated by the Dio cache interceptor using
/// the origin's ETag/Last-Modified headers. Byte resources (generation refs,
/// resource indexes, blobs) are content-addressed and fetched with
/// `CachePolicy.noCache` so they are not managed by the HTTP cache.
class RemoteCatalogService {
  RemoteCatalogService({required this.dio, required this.originUrl});

  final Dio dio;
  final String originUrl;
  Dio? _blobDio;

  /// Lazily-created blob-specific Dio without the cache interceptor.
  Dio get blobDio => _blobDio ??= createBlobDio();

  /// Options for index/pointer protobuf fetches (server.pb2, resources.pb2,
  /// releases.pb2). These go through the main [dio] whose cache interceptor
  /// must be told to skip them via [nonManagedCachePolicy].
  static final Options _indexOptions = nonManagedCachePolicy.toRequestOptions().copyWith(
    responseType: ResponseType.bytes,
  );

  /// Options for blob fetches only. Blobs use [blobDio] which has no cache
  /// interceptor, so no cache-control headers are injected. This prevents
  /// CDN/origin servers from sending `Connection: close`, allowing TCP
  /// connection reuse and avoiding a fresh TLS handshake per blob.
  ///
  /// `Connection` is a forbidden header in browsers (the browser owns
  /// connection pooling), so it is only set on native platforms.
  static final Options _blobOptions = Options(
    responseType: ResponseType.bytes,
    headers: kIsWeb ? null : {"Connection": "keep-alive"},
  );

  Uri _buildUri(String relativePath) {
    final normalizedOrigin = originUrl.endsWith("/") ? originUrl : "$originUrl/";
    return Uri.parse("${normalizedOrigin}efa/v2/$relativePath");
  }

  // ── Channel discovery ──────────────────────────────────────────────────────

  /// GET `channels/heads/channels.json`
  ///
  /// Remote spec uses `defaultChannel`, while the client model stores `active`.
  /// We map the key before parsing.
  Future<Either<CatalogError, ChannelRegistry>> fetchChannelRegistry() async {
    final uri = _buildUri("channels/heads/channels.json");
    return _fetchJson(uri, (json) {
      final mapped = Map<String, dynamic>.from(json);
      if (mapped.containsKey("defaultChannel") && !mapped.containsKey("active")) {
        mapped["active"] = mapped["defaultChannel"];
      }
      mapped.putIfAbsent("active", () => "");
      if (mapped.containsKey("channels") && mapped["channels"] is! Map<String, dynamic>) {
        throw const FormatException("Channel registry channels must be an object");
      }
      return ChannelRegistry.fromJson(mapped);
    });
  }

  /// GET `channels/heads/{channel}/metadata.json`
  Future<Either<CatalogError, ChannelHeadMeta>> fetchHeadMeta(String channelName) async {
    final uri = _buildUri("channels/heads/$channelName/metadata.json");
    return _fetchJson(uri, ChannelHeadMeta.fromJson);
  }

  // ── Generation fetch ───────────────────────────────────────────────────────

  /// GET `channels/refs/{generationHash}/server.pb2`
  Future<Either<CatalogError, Uint8List>> fetchServerIndex(String generationHash) async {
    final uri = _buildUri("channels/refs/$generationHash/server.pb2");
    return _fetchBytes(uri);
  }

  /// GET `channels/refs/{generationHash}/resources.pb2`
  Future<Either<CatalogError, Uint8List>> fetchGenerationResources(String generationHash) async {
    final uri = _buildUri("channels/refs/$generationHash/resources.pb2");
    return _fetchBytes(uri);
  }

  /// GET `channels/refs/{generationHash}/releases.pb2`
  Future<Either<CatalogError, Uint8List>> fetchGenerationPointer(String generationHash) async {
    final uri = _buildUri("channels/refs/$generationHash/releases.pb2");
    return _fetchBytes(uri);
  }

  /// GET `channels/refs/{generationHash}/history.pb2`
  ///
  /// The per-generation promoted/published snapshot history (ServerHistory).
  Future<Either<CatalogError, Uint8List>> fetchServerHistory(String generationHash) async {
    final uri = _buildUri("channels/refs/$generationHash/history.pb2");
    return _fetchBytes(uri);
  }

  // ── Release fetch ───────────────────────────────────────────────────────────

  /// GET `assets/resources/{snapshotHash}/metadata.json`
  Future<Either<CatalogError, ResourceSnapshotMeta>> fetchResourceSnapshotMeta(
    String snapshotHash,
  ) async {
    final uri = _buildUri("assets/resources/$snapshotHash/metadata.json");
    return _fetchJson(uri, ResourceSnapshotMeta.fromJson);
  }

  /// GET `assets/resources/{snapshotHash}/resources.pb2`
  Future<Either<CatalogError, Uint8List>> fetchResourceIndex(String snapshotHash) async {
    final uri = _buildUri("assets/resources/$snapshotHash/resources.pb2");
    return _fetchBytes(uri);
  }

  /// GET `assets/releases/{snapshotHash}/releases.pb2`
  Future<Either<CatalogError, Uint8List>> fetchReleaseIndex(String snapshotHash) async {
    final uri = _buildUri("assets/releases/$snapshotHash/releases.pb2");
    return _fetchBytes(uri);
  }

  // ── Blob fetch ─────────────────────────────────────────────────────────────

  /// GET `assets/blobs/{2c}/{identHash}/{contentHash}`
  ///
  /// Blobs are content-addressed and non-managed: the HTTP cache interceptor is
  /// bypassed and the caller is responsible for writing to the asset store.
  ///
  /// [onReceiveProgress] reports cumulative received bytes for the response,
  /// enabling byte-level progress for large blobs.
  Future<Either<CatalogError, Uint8List>> fetchBlob(
    String identHash,
    String contentHash, {
    ProgressCallback? onReceiveProgress,
  }) async {
    final uri = _blobUri(identHash, contentHash);
    return _fetchBytes(
      uri,
      dio: blobDio,
      options: _blobOptions,
      onReceiveProgress: onReceiveProgress,
    );
  }

  /// The content-addressed URI for a blob or artifact.
  ///
  /// Exposed so callers (e.g. APK downloader) can build the exact URL for
  /// content-addressed resources that are fetched outside the shared HTTP cache.
  Uri blobUri(String identHash, String contentHash) {
    final prefix = identHash.substring(0, 2);
    return _buildUri("assets/blobs/$prefix/$identHash/$contentHash");
  }

  Uri _blobUri(String identHash, String contentHash) => blobUri(identHash, contentHash);

  // ── Private helpers ────────────────────────────────────────────────────────

  Future<Either<CatalogError, T>> _fetchJson<T>(
    Uri uri,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final response = await dio.getUri<String>(uri);
      final data = response.data;
      if (data == null) {
        return Left(_schemaError(uri));
      }
      final decoded = jsonDecode(data) as Object?;
      if (decoded is! Map<String, dynamic>) {
        return Left(_schemaError(uri));
      }
      return Right(fromJson(decoded));
    } on DioException catch (e) {
      return Left(_mapDioException(e, uri));
    } on FormatException catch (e, stackTrace) {
      warning("Invalid catalog JSON for $uri: $e", stackTrace: stackTrace);
      return Left(_schemaError(uri));
    } on TypeError catch (e, stackTrace) {
      warning("Invalid catalog schema for $uri: $e", stackTrace: stackTrace);
      return Left(_schemaError(uri));
    } catch (e, stackTrace) {
      warning("Unexpected catalog failure for $uri: $e", stackTrace: stackTrace);
      return Left(CatalogNetworkError(error: Errors.unexpected(), retryable: false));
    }
  }

  static const _maxFetchAttempts = 3;

  static bool _isRetryable(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.connectionError => true,
    DioExceptionType.badResponse => (e.response?.statusCode ?? 0) >= 500,
    _ => false,
  };

  Future<Either<CatalogError, Uint8List>> _fetchBytes(
    Uri uri, {
    Dio? dio,
    Options? options,
    ProgressCallback? onReceiveProgress,
  }) async {
    final d = dio ?? this.dio;
    for (var attempt = 1; ; attempt++) {
      try {
        final response = await d.getUri<Uint8List>(
          uri,
          options: options ?? _indexOptions,
          onReceiveProgress: onReceiveProgress,
        );
        final data = response.data;
        if (data == null || data.isEmpty) {
          return Left(_schemaError(uri));
        }
        return Right(data);
      } on DioException catch (e) {
        if (attempt < _maxFetchAttempts && _isRetryable(e)) {
          await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
          continue;
        }
        return Left(_mapDioException(e, uri));
      } catch (e, stackTrace) {
        warning("Unexpected catalog failure for $uri: $e", stackTrace: stackTrace);
        return Left(CatalogNetworkError(error: Errors.unexpected(), retryable: false));
      }
    }
  }

  CatalogError _mapDioException(DioException exception, Uri uri) {
    warning("Catalog request failed for $uri: $exception", stackTrace: exception.stackTrace);
    final status = exception.response?.statusCode;
    final payload = exception.response?.data;
    final upstream = ErrorInfo.tryParse(
      payload is List<int> ? utf8.decode(payload, allowMalformed: true) : payload,
    );
    if (status == 404) {
      return CatalogNotFoundError(
        error: upstream ?? Errors.catalogNotFound(path: _catalogPath(uri)),
      );
    }
    final transport = switch (exception.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => true,
      _ => false,
    };
    return CatalogNetworkError(
      error:
          upstream ??
          (transport
              ? Errors.networkUnavailable()
              : status != null
              ? Errors.catalogHttpError(path: _catalogPath(uri), statusCode: status)
              : Errors.unexpected()),
      statusCode: status,
      retryable: _isRetryable(exception) || status == 429,
      cancelled: exception.type == DioExceptionType.cancel,
    );
  }

  CatalogParseError _schemaError(Uri uri) =>
      CatalogParseError(error: Errors.catalogSchemaError(path: _catalogPath(uri)));

  // Exclude the origin, credentials, and query parameters from safe attributes.
  String _catalogPath(Uri uri) {
    final prefix = _buildUri("").path;
    return uri.path.startsWith(prefix) ? uri.path.substring(prefix.length) : "";
  }
}
