@TestOn("vm")
library;

import "dart:convert";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/efa_platform_client.dart";
import "package:efa_proto/fit_request.pb.dart";
import "package:efa_proto/fit_snapshot.pb.dart" show DamageProfile;
import "package:eve_fit_assistant/features/fit_io/snapshot_upload_api.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options, List<int> body) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        body.addAll(chunk);
      }
    }
    return _onFetch(options, body);
  }

  @override
  void close({bool force = false}) {}
}

const _origin = "https://api.efa-tech.dev";

FitUploadRequest _request() => FitUploadRequest(
  serverId: "Serenity",
  snapshotHash: "hash",
  fitName: "Test",
  lastModifiedMs: Int64(1),
  fit: FitState(
    shipTypeId: 12017,
    damageProfile: DamageProfile(em: 0.25, thermal: 0.25, kinetic: 0.25, explosive: 0.25),
  ),
);

/// Builds the injected transport: a fake adapter, optionally behind the same
/// bearer-attaching interceptor shape the platform session's authed Dio uses.
Dio _dioWith(
  Future<ResponseBody> Function(RequestOptions options, List<int> body) onFetch, {
  String? accessToken,
}) {
  final dio = Dio(BaseOptions())..httpClientAdapter = _FakeAdapter(onFetch);
  if (accessToken != null) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers["Authorization"] = "Bearer $accessToken";
          handler.next(options);
        },
      ),
    );
  }
  return dio;
}

Dio _jsonResponse(Object body, int status) => _dioWith(
  (options, _) async => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ["application/json"],
    },
  ),
);

Dio _emptyResponse(int status) =>
    _dioWith((options, _) async => ResponseBody.fromBytes(Uint8List(0), status));

Future<FitUploadException> _submitFailure(Dio dio) async {
  try {
    await FitSnapshotUploadApi().submit(_request(), dio: dio, origin: _origin);
  } on FitUploadException catch (e) {
    return e;
  }
  fail("expected a FitUploadException");
}

void main() {
  test("submits a protobuf body through the authed dio and decodes the response", () async {
    RequestOptions? captured;
    List<int>? capturedBody;
    final dio = _dioWith((options, body) async {
      captured = options;
      capturedBody = body;
      return ResponseBody.fromString(
        jsonEncode({
          "postId": "post-1",
          "fitHash": "abc123",
          "alreadyExisted": true,
          "postUrl": "https://platform.efa-tech.dev/post/post-1",
        }),
        201,
        headers: {
          Headers.contentTypeHeader: ["application/json"],
        },
      );
    }, accessToken: "account-access-token");

    final response = await FitSnapshotUploadApi().submit(_request(), dio: dio, origin: _origin);

    expect(response.postId, "post-1");
    expect(response.fitHash, "abc123");
    expect(response.alreadyExisted, isTrue);
    expect(response.postUrl, "https://platform.efa-tech.dev/post/post-1");
    expect(response.origin, _origin);
    expect(response.snapshotHash, isNull);
    expect(response.snapshotFallback, isFalse);

    expect(captured?.path, "$_origin/platform/internal/posts");
    expect(captured?.method, "POST");
    // The bearer header arrives via the injected authed dio, not the API.
    expect(captured?.headers["Authorization"], "Bearer account-access-token");
    expect(captured?.contentType, "application/x-protobuf");
    final decoded = FitUploadRequest.fromBuffer(capturedBody!);
    expect(decoded.serverId, "Serenity");
    expect(decoded.fit.shipTypeId, 12017);
  });

  test("decodes the snapshot variant fields of the response", () async {
    final dio = _jsonResponse({
      "postId": "post-2",
      "fitHash": "abc123",
      "alreadyExisted": false,
      "snapshotHash": "ff00",
      "snapshotFallback": true,
      "postUrl": "https://platform.efa-tech.dev/post/post-2",
    }, 201);

    final response = await FitSnapshotUploadApi().submit(_request(), dio: dio, origin: _origin);

    expect(response.snapshotHash, "ff00");
    expect(response.snapshotFallback, isTrue);
  });

  test("rejects a non-object success body as unexpected", () async {
    final dio = _jsonResponse([1, 2, 3], 201);

    final e = await _submitFailure(dio);
    expect(e.errorInfo.id, ErrorIds.unexpected);
    expect(e.statusCode, 201);
  });

  test("rejects a malformed success payload as unexpected", () async {
    final dio = _jsonResponse({"postId": "post-1"}, 201);

    final e = await _submitFailure(dio);
    expect(e.errorInfo.id, ErrorIds.unexpected);
  });

  group("additive envelopes", () {
    test("decodes the snapshot-incomplete payload with its fallback candidate", () async {
      final dio = _jsonResponse({
        "error": "snapshot_incomplete",
        "message": "snapshot not registered: Serenity/hash",
        "error_id": 32004,
        "tag": "platform.fit-storage.snapshot-incomplete",
        "attributes": {
          "server_id": "Serenity",
          "snapshot_hash": "hash",
          "latest_snapshot_hash": "aa11",
        },
        "latest_snapshot_hash": "aa11",
      }, 409);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformFitStorageSnapshotIncomplete);
      expect(e.errorInfo.tag, "platform.fit-storage.snapshot-incomplete");
      expect(e.errorInfo.attributes["server_id"], "Serenity");
      expect(e.errorInfo.attributes["snapshot_hash"], "hash");
      expect(e.latestSnapshotHash, "aa11");
      // Legacy fields stay available as diagnostics.
      expect(e.legacyCode, "snapshot_incomplete");
      expect(e.legacyMessage, "snapshot not registered: Serenity/hash");
      expect(e.statusCode, 409);
    });

    test("decodes a canonical envelope", () async {
      final dio = _jsonResponse({
        "error": {
          "id": 32006,
          "tag": "platform.fit-storage.validation-failed",
          "attributes": {"issue_count": 2},
        },
        "issues": [
          {"slot_type": "High", "index": 0},
          {"slot_type": "Low", "index": 1},
        ],
      }, 422);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformFitStorageValidationFailed);
      expect(e.errorInfo.attributes["issue_count"], 2);
      expect(e.issues, isA<List<Object?>>());
    });

    test("preserves IDs and attributes unknown to this build", () async {
      final dio = _jsonResponse({
        "error": "future_thing",
        "message": "from a newer server",
        "error_id": 32999,
        "tag": "platform.fit-storage.future-thing",
        "attributes": {"detail": "x", "count": 3},
      }, 422);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, 32999);
      expect(e.errorInfo.tag, "platform.fit-storage.future-thing");
      expect(e.errorInfo.attributes, {"detail": "x", "count": 3});
      // Unknown to this build, so presentation falls back while keeping errno.
      expect(e.errorInfo.definition, isNull);
    });

    test("numeric identity wins over conflicting legacy code and status", () async {
      final dio = _jsonResponse({
        "error": "snapshot_incomplete",
        "message": "legacy message",
        "error_id": 32999,
        "tag": "future.error",
        "attributes": {"source": "new server"},
      }, 403);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, 32999);
      expect(e.errorInfo.tag, "future.error");
      expect(e.errorInfo.attributes, {"source": "new server"});
      expect(e.latestSnapshotHash, isNull);
    });
  });

  group("temporary legacy fallback", () {
    test("maps the legacy snapshot-incomplete envelope and its sibling hash", () async {
      final dio = _jsonResponse({
        "error": "snapshot_incomplete",
        "message": "snapshot not registered: Serenity/hash",
        "latest_snapshot_hash": "aa11",
      }, 409);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformFitStorageSnapshotIncomplete);
      expect(e.latestSnapshotHash, "aa11");
      expect(e.errorInfo.attributes["latest_snapshot_hash"], "aa11");
    });

    test("maps the legacy snapshot-incomplete envelope without a candidate", () async {
      final dio = _jsonResponse({"error": "snapshot_incomplete", "message": "not registered"}, 409);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformFitStorageSnapshotIncomplete);
      expect(e.latestSnapshotHash, isNull);
    });

    test("maps legacy validation failures, deriving the issue count", () async {
      const issues = [
        {"slot_type": "High", "index": 0, "severity": "Error", "kind": "ModuleState"},
      ];
      final dio = _jsonResponse({
        "error": "validation_failed",
        "message": "fit failed engine validation",
        "issues": issues,
      }, 422);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformFitStorageValidationFailed);
      expect(e.errorInfo.attributes["issue_count"], 1);
      // The raw array stays on the exception for logs, never in attributes.
      expect(e.issues, issues);
      expect(e.errorInfo.attributes.containsKey("issues"), isFalse);
    });

    test("maps the remaining legacy string codes", () async {
      final cases = {
        "unknown_type": ErrorIds.platformFitStorageUnknownType,
        "bad_request": ErrorIds.platformFitStorageMalformedRequest,
        "not_found": ErrorIds.platformFitStorageRouteNotFound,
        "invalid_token": ErrorIds.platformAccountAccessTokenInvalid,
        "forbidden": ErrorIds.platformAccountPermissionDenied,
        "internal": ErrorIds.unexpected,
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        final message = key == "unknown_type" ? "unknown type id: 12345" : "m";
        final status = key == "unknown_type" ? 422 : 400;
        final dio = _jsonResponse({"error": key, "message": message}, status);
        final e = await _submitFailure(dio);
        expect(e.errorInfo.id, value, reason: key);
        expect(e.legacyCode, key);
        if (key == "forbidden") {
          expect(e.errorInfo.attributes["action"], "unknown");
        }
      }
    });

    test("does not fabricate required legacy attributes", () async {
      final unknownType = await _submitFailure(
        _jsonResponse({"error": "unknown_type", "message": "unparseable diagnostic"}, 422),
      );
      expect(unknownType.errorInfo.id, ErrorIds.unexpected);

      final validation = await _submitFailure(
        _jsonResponse({"error": "validation_failed", "message": "validation failed"}, 422),
      );
      expect(validation.errorInfo.id, ErrorIds.unexpected);
    });

    test("recovers a legacy unknown-type required attribute from its diagnostic", () async {
      final e = await _submitFailure(
        _jsonResponse({"error": "unknown_type", "message": "unknown type id: 98765"}, 422),
      );
      expect(e.errorInfo.id, ErrorIds.platformFitStorageUnknownType);
      expect(e.errorInfo.attributes["type_id"], 98765);
    });

    test("does not invent unavailable legacy optional fallback diagnostics", () async {
      final e = await _submitFailure(
        _jsonResponse({
          "error": "snapshot_incomplete",
          "message": "snapshot not registered: Serenity/hash",
        }, 409),
      );
      expect(e.errorInfo.attributes["server_id"], "Serenity");
      expect(e.errorInfo.attributes["snapshot_hash"], "hash");
      expect(e.errorInfo.attributes.containsKey("latest_snapshot_hash"), isFalse);
      expect(e.latestSnapshotHash, isNull);
    });

    test("falls back to the status code when the body is empty or not JSON", () async {
      final cases = {
        400: ErrorIds.platformFitStorageMalformedRequest,
        401: ErrorIds.platformAccountAccessTokenInvalid,
        403: ErrorIds.platformAccountPermissionDenied,
        404: ErrorIds.platformFitStorageRouteNotFound,
        409: ErrorIds.platformFitStorageSnapshotIncomplete,
        422: ErrorIds.unexpected,
        500: ErrorIds.unexpected,
      };
      for (final MapEntry(:key, :value) in cases.entries) {
        final e = await _submitFailure(_emptyResponse(key));
        expect(e.errorInfo.id, value, reason: "status $key");
        expect(e.statusCode, key);
      }

      final html = _dioWith(
        (options, _) async => ResponseBody.fromString(
          "<html><body>404 Not Found</body></html>",
          404,
          headers: {
            Headers.contentTypeHeader: ["text/html"],
          },
        ),
      );
      expect((await _submitFailure(html)).errorInfo.id, ErrorIds.platformFitStorageRouteNotFound);
    });

    test("ignores a legacy body without a known code or attributes", () async {
      final dio = _jsonResponse({"message": "token expired"}, 401);

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformAccountAccessTokenInvalid);
      expect(e.legacyMessage, "token expired");
    });
  });

  group("transport and wrapped failures", () {
    test("maps connection failures to network-unavailable", () async {
      final dio = _dioWith((options, body) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: "unreachable",
        );
      });

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.networkUnavailable);
    });

    test("maps a wrapped account-api failure without status to network-unavailable", () async {
      // The session interceptor wraps a failed token refresh in a bare
      // DioException; an AccountApiException without a status code means the
      // refresh request never received a response.
      final dio = _dioWith((options, body) async {
        throw DioException(requestOptions: options, error: const AccountApiException(null));
      });

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.networkUnavailable);
    });

    test("surfaces the wrapped account-api failure's typed payload", () async {
      final dio = _dioWith((options, body) async {
        throw DioException(
          requestOptions: options,
          error: AccountApiException(
            429,
            "rate_limited",
            "slow down",
            30,
            Errors.platformAccountRateLimited(retryAfterSeconds: 30),
          ),
        );
      });

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.platformAccountRateLimited);
      expect(e.errorInfo.attributes["retry_after_seconds"], 30);
      expect(e.legacyCode, "rate_limited");
    });

    test("maps a wrapped account-api failure without payload to unexpected", () async {
      final dio = _dioWith((options, body) async {
        throw DioException(
          requestOptions: options,
          error: const AccountApiException(500, "internal", "boom"),
        );
      });

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.unexpected);
    });

    test("keeps the type and cause for unknown dio failures", () async {
      final dio = _dioWith((options, body) async {
        throw DioException(requestOptions: options, error: StateError("boom"));
      });

      final e = await _submitFailure(dio);
      expect(e.errorInfo.id, ErrorIds.unexpected);
      expect(e.legacyMessage, contains("boom"));
    });
  });
}
