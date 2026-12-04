import "dart:convert";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/efa_platform_client.dart";
import "package:efa_proto/fit_request.pb.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Injectable seam for the upload API, so tests can substitute a fake transport.
final fitSnapshotUploadApiProvider = Provider<FitSnapshotUploadApi>(
  (Ref ref) => FitSnapshotUploadApi(),
);

/// Failure of a fit upload to the platform.
///
/// [errorInfo] is the primary payload and the only dispatch key feature code
/// may use: it is decoded from the server's canonical (`{error: {id, tag,
/// attributes}}`) or additive (`{error: code, message, error_id, tag,
/// attributes}`) envelope with unknown IDs and attributes preserved, or
/// resolved by the legacy fallback below for pre-registry responses. Client
/// side transport failures carry [ErrorIds.networkUnavailable] (1001) and
/// otherwise unregistered failures [ErrorIds.unexpected] (1000).
///
/// The remaining fields are compatibility diagnostics for logs and technical
/// details; they are never primary user copy and never feature dispatch keys.
class FitUploadException implements Exception {
  const FitUploadException(
    this.errorInfo, {
    this.legacyCode,
    this.legacyMessage,
    this.issues,
    this.statusCode,
  });

  /// Registered identity of the failure.
  final ErrorInfo errorInfo;

  /// Legacy envelope `error` string code, when the server sent one.
  final String? legacyCode;

  /// Raw server `message` (or transport diagnostic). Not localized UI copy.
  final String? legacyMessage;

  /// Raw `issues` array from the worker's legacy `validation_failed` envelope
  /// (`[{slot_type, index, severity, kind}]`), kept as decoded JSON for logs.
  final Object? issues;

  /// HTTP status of the failed response, when one was received.
  final int? statusCode;

  /// The server's newest completed snapshot for the requested server, from
  /// the snapshot-incomplete (32004) payload: the typed attribute on
  /// canonical/additive envelopes, the legacy sibling field on temp legacy
  /// ones (normalized into the attributes by the adapter). Present iff the
  /// platform can offer a consented latest-snapshot fallback.
  String? get latestSnapshotHash {
    final value = errorInfo.attributes["latest_snapshot_hash"];
    return value is String ? value : null;
  }

  @override
  String toString() {
    final buffer = StringBuffer("FitUploadException(${formatErrno(errorInfo.id)} ${errorInfo.tag}");
    if (statusCode != null) buffer.write(", status: $statusCode");
    if (legacyCode != null) buffer.write(", legacy code: $legacyCode");
    if (legacyMessage != null) buffer.write(": $legacyMessage");
    if (issues != null) buffer.write(", issues: ${jsonEncode(issues)}");
    return "$buffer)";
  }
}

/// Result of `POST /platform/internal/posts`: the post is a fresh publication
/// event (UUID) backed by the content-addressed fit.
class FitPostSubmitResult {
  const FitPostSubmitResult({
    required this.postId,
    required this.fitHash,
    required this.alreadyExisted,
    required this.postUrl,
    required this.origin,
    this.snapshotHash,
    this.snapshotFallback = false,
  });

  factory FitPostSubmitResult.fromJson(Map<String, dynamic> json, {required String origin}) =>
      FitPostSubmitResult(
        postId: json["postId"] as String,
        fitHash: json["fitHash"] as String,
        alreadyExisted: json["alreadyExisted"] as bool,
        postUrl: json["postUrl"] as String,
        origin: origin,
        snapshotHash: json["snapshotHash"] as String?,
        snapshotFallback: json["snapshotFallback"] as bool? ?? false,
      );

  final String postId;
  final String fitHash;
  final bool alreadyExisted;

  /// The data snapshot that actually computed the stored fit. Differs from
  /// the uploaded selector iff [snapshotFallback] is true. Null only when the
  /// platform predates variant reporting.
  final String? snapshotHash;

  /// True when the requested snapshot was not registered on the platform and
  /// the fit was reproduced with the server's latest completed snapshot (the
  /// uploader consented via `allow_latest_snapshot_fallback`).
  final bool snapshotFallback;

  /// The post page URL on the platform site, provided by the worker
  /// (`$PLATFORM_SITE_ORIGIN/post/<postId>`). Share flows redirect the user
  /// here instead of the raw snapshot endpoints (which download protobuf).
  final String postUrl;

  /// The origin the upload went to, kept for diagnostics: preview and
  /// production use separate databases and fit-storage bindings.
  final String origin;
}

/// Client for the platform's public front (`worker/efa-platform-api`,
/// `{origin}/platform/internal`).
class FitSnapshotUploadApi {
  /// Submits the upload through the session's authenticated Dio (the access
  /// token is attached — and refreshed on 401 — by the session interceptor).
  Future<FitPostSubmitResult> submit(
    FitUploadRequest request, {
    required Dio dio,
    required String origin,
  }) async {
    try {
      final response = await dio.post<Object>(
        "$origin/platform/internal/posts",
        data: request.writeToBuffer(),
        options: Options(contentType: "application/x-protobuf"),
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw FitUploadException(Errors.unexpected(), statusCode: response.statusCode);
      }
      return FitPostSubmitResult.fromJson(data, origin: origin);
    } on DioException catch (e) {
      throw _mapDioException(e, request);
    } on FitUploadException {
      rethrow;
    } on Object catch (e) {
      throw FitUploadException(Errors.unexpected(), legacyMessage: "$e");
    }
  }

  FitUploadException _mapDioException(DioException e, FitUploadRequest request) {
    final statusCode = e.response?.statusCode;
    final body = _decodeErrorBody(e.response?.data);

    // Canonical/additive envelope wins; the temporary legacy fallback covers
    // pre-registry string codes and bare statuses. Both resolve to an exact
    // numeric identity so feature code never dispatches on strings or status.
    final resolved =
        body?.info ??
        _legacyCodeErrorInfo(
          body?.error,
          body?.issues,
          body?.message,
          serverId: request.serverId,
          snapshotHash: request.snapshotHash,
        ) ??
        _statusErrorInfo(
          statusCode,
          body?.issues,
          serverId: request.serverId,
          snapshotHash: request.snapshotHash,
        );
    if (resolved != null) {
      return FitUploadException(
        _withLatestSnapshotHash(resolved, body?.latestSnapshotHash),
        legacyCode: body?.error,
        legacyMessage: body?.message,
        issues: body?.issues,
        statusCode: statusCode,
      );
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return FitUploadException(Errors.networkUnavailable(), legacyMessage: e.message);
    }
    // The session interceptor wraps non-Dio failures (e.g. an
    // AccountApiException from a failed token refresh) in a bare
    // DioException with no message or response; surface the wrapped cause's
    // typed payload instead of an opaque "unexpected".
    final cause = e.error;
    if (cause is AccountApiException) {
      final causeInfo = cause.errorInfo;
      if (causeInfo != null) {
        return FitUploadException(causeInfo, legacyCode: cause.code, legacyMessage: cause.message);
      }
      if (cause.statusCode == null) {
        return FitUploadException(Errors.networkUnavailable(), legacyMessage: cause.message);
      }
      return FitUploadException(Errors.unexpected(), legacyMessage: "$cause");
    }
    final description = StringBuffer(e.message ?? e.type.name);
    if (cause != null) {
      description.write(": $cause");
    }
    return FitUploadException(Errors.unexpected(), legacyMessage: description.toString());
  }

  /// Temporary legacy fallback: pre-registry responses carry only the legacy
  /// string code (and sibling fields), so the adapter maps them to the exact
  /// registered identities the additive producers now ship. Fit-storage codes
  /// reuse the server's 320xx IDs; the platform front's auth/ACL codes reuse
  /// the auth domain's 30010/30013. Removed once every producer ships
  /// additive envelopes.
  static ErrorInfo? _legacyCodeErrorInfo(
    String? code,
    Object? issues,
    String? message, {
    required String serverId,
    required String snapshotHash,
  }) => switch (code) {
    "snapshot_incomplete" => ErrorInfo(
      id: ErrorIds.platformFitStorageSnapshotIncomplete,
      tag: "platform.fit-storage.snapshot-incomplete",
      attributes: {"server_id": serverId, "snapshot_hash": snapshotHash},
    ),
    "unknown_type" => _legacyUnknownTypeInfo(message),
    "validation_failed" => _validationFailedInfo(issues),
    "bad_request" => Errors.platformFitStorageMalformedRequest(),
    "not_found" => Errors.platformFitStorageRouteNotFound(),
    "invalid_token" => Errors.platformAccountAccessTokenInvalid(),
    "forbidden" => const ErrorInfo(
      id: ErrorIds.platformAccountPermissionDenied,
      tag: "platform.account.permission-denied",
    ),
    "internal" => Errors.unexpected(),
    _ => null,
  };

  /// Legacy fit-storage error copy embeds the numeric type ID. Parse only
  /// that documented field into the registered scalar attribute; never use
  /// the message to select an error identity.
  static ErrorInfo _legacyUnknownTypeInfo(String? message) {
    final match = RegExp(r"^unknown type id: (-?\d+)$").firstMatch(message ?? "");
    final typeId = match == null ? null : int.tryParse(match.group(1)!);
    return typeId == null
        ? const ErrorInfo(
            id: ErrorIds.platformFitStorageUnknownType,
            tag: "platform.fit-storage.unknown-type",
          )
        : Errors.platformFitStorageUnknownType(typeId: typeId);
  }

  /// Status-only fallback for responses with no decodable envelope at all
  /// (empty body, proxy HTML page). Same identity mapping as the legacy code
  /// table above.
  static ErrorInfo? _statusErrorInfo(
    int? statusCode,
    Object? issues, {
    required String serverId,
    required String snapshotHash,
  }) {
    if (statusCode == null) return null;
    return switch (statusCode) {
      400 => Errors.platformFitStorageMalformedRequest(),
      401 => Errors.platformAccountAccessTokenInvalid(),
      403 => const ErrorInfo(
        id: ErrorIds.platformAccountPermissionDenied,
        tag: "platform.account.permission-denied",
      ),
      404 => Errors.platformFitStorageRouteNotFound(),
      409 => ErrorInfo(
        id: ErrorIds.platformFitStorageSnapshotIncomplete,
        tag: "platform.fit-storage.snapshot-incomplete",
        attributes: {"server_id": serverId, "snapshot_hash": snapshotHash},
      ),
      // A bare 422 does not identify whether the fit-storage rejection was
      // unknown_type (which needs type_id) or validation_failed (which needs
      // issue_count). Do not manufacture a specific identity or fake attrs.
      422 => issues is List ? _validationFailedInfo(issues) : Errors.unexpected(),
      >= 500 => Errors.unexpected(),
      _ => null,
    };
  }

  /// The legacy `validation_failed` envelope carries the issue list as a
  /// sibling array; the registry attributes hold only its scalar count.
  static ErrorInfo _validationFailedInfo(Object? issues) => issues is List
      ? Errors.platformFitStorageValidationFailed(issueCount: issues.length)
      : const ErrorInfo(
          id: ErrorIds.platformFitStorageValidationFailed,
          tag: "platform.fit-storage.validation-failed",
        );

  /// Normalizes the fallback candidate into the typed attribute so the
  /// consent flow reads one path regardless of envelope generation.
  static ErrorInfo _withLatestSnapshotHash(ErrorInfo info, String? legacyLatest) {
    if (info.id != ErrorIds.platformFitStorageSnapshotIncomplete ||
        legacyLatest == null ||
        info.attributes["latest_snapshot_hash"] is String) {
      return info;
    }
    return ErrorInfo(
      id: info.id,
      tag: info.tag,
      attributes: {...info.attributes, "latest_snapshot_hash": legacyLatest},
    );
  }

  ({String? error, String? message, Object? issues, String? latestSnapshotHash, ErrorInfo? info})?
  _decodeErrorBody(Object? data) {
    final String? text = switch (data) {
      final Uint8List bytes => utf8.decode(bytes, allowMalformed: true),
      final List<int> bytes => utf8.decode(bytes, allowMalformed: true),
      final String text => text,
      _ => null,
    };
    final Map<String, dynamic> json;
    if (data is Map<String, dynamic>) {
      json = data;
    } else if (text != null) {
      try {
        json = jsonDecode(text) as Map<String, dynamic>;
      } on Object {
        return null;
      }
    } else {
      return null;
    }
    return (
      error: json["error"] is String ? json["error"] as String : null,
      message: json["message"] is String ? json["message"] as String : null,
      issues: json["issues"],
      latestSnapshotHash: json["latest_snapshot_hash"] is String
          ? json["latest_snapshot_hash"] as String
          : null,
      info: ErrorInfo.tryParse(json),
    );
  }
}
