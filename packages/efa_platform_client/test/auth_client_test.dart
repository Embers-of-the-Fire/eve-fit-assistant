@TestOn("vm")
library;

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/src/auth_client.dart";
import "package:efa_platform_client/src/error_envelope.dart";
import "package:efa_platform_client/src/jwt.dart";
import "package:flutter_test/flutter_test.dart";

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this._onFetch);

  final Future<ResponseBody> Function(RequestOptions options) _onFetch;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _onFetch(options);

  @override
  void close({bool force = false}) {}
}

const _origin = "https://api.efa-tech.dev";

AccountApiClient _clientWith(
  Future<ResponseBody> Function(RequestOptions options) onFetch, {
  String origin = _origin,
  String? cfAccessClientId,
  String? cfAccessClientSecret,
}) => AccountApiClient(
  origin: origin,
  cfAccessClientId: cfAccessClientId,
  cfAccessClientSecret: cfAccessClientSecret,
  dio: Dio(BaseOptions())..httpClientAdapter = _FakeAdapter(onFetch),
);

ResponseBody _json(Object body, [int status = 200, Map<String, List<String>>? headers]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ["application/json"],
        ...?headers,
      },
    );

const _pair = {"accessToken": "access-1", "refreshToken": "refresh-1", "expiresIn": 900};

void main() {
  group("endpoints", () {
    test("login posts to /platform/auth/login and decodes the token pair", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json(_pair);
      });

      final pair = await client.login(email: "Capsuleer@Example.com", password: "secret-pw");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/login");
      expect(captured?.method, "POST");
      expect(captured?.data, {"email": "Capsuleer@Example.com", "password": "secret-pw"});
      expect(pair.accessToken, "access-1");
      expect(pair.refreshToken, "refresh-1");
      expect(pair.expiresIn, 900);
    });

    test("signup forwards the locale when set", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json({"userId": "u-1"}, 201);
      });

      await client.signup(email: "a@b.c", password: "secret-pw", locale: "zh");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/signup");
      expect(captured?.data, {"email": "a@b.c", "password": "secret-pw", "locale": "zh"});
    });

    test("signup omits the locale when unset", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json({"userId": "u-1"}, 201);
      });

      await client.signup(email: "a@b.c", password: "secret-pw");

      expect(captured?.data, {"email": "a@b.c", "password": "secret-pw"});
    });

    test("signupResend posts to /platform/auth/signup/resend with the locale", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json({"ok": true});
      });

      await client.signupResend(email: "a@b.c", locale: "zh");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/signup/resend");
      expect(captured?.method, "POST");
      expect(captured?.data, {"email": "a@b.c", "locale": "zh"});
    });

    test("verifyEmail decodes the token pair", () async {
      final client = _clientWith((options) async => _json(_pair));
      final pair = await client.verifyEmail(email: "a@b.c", code: "123456");
      expect(pair.refreshToken, "refresh-1");
    });

    test("deregister sends the access token as Bearer", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json({"ok": true});
      });

      await client.deregister(accessToken: "access-1", password: "secret-pw");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/deregister");
      expect(captured?.headers["Authorization"], "Bearer access-1");
      expect(captured?.data, {"password": "secret-pw"});
    });

    test("account sends the access token as Bearer and decodes the account info", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json({
          "userId": "u-1",
          "email": "a@b.c",
          "roles": ["user"],
          "permissions": ["post:create", "post:delete:own"],
        });
      });

      final info = await client.account(accessToken: "access-1");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/account");
      expect(captured?.headers["Authorization"], "Bearer access-1");
      expect(info.userId, "u-1");
      expect(info.roles, ["user"]);
      expect(info.permissions, ["post:create", "post:delete:own"]);
    });

    test("account rejects a malformed account info body as a local parsing failure", () async {
      for (final body in [
        {"userId": 1, "email": "a@b.c", "roles": <String>[], "permissions": <String>[]},
        {
          "userId": "u-1",
          "email": "a@b.c",
          "roles": ["user", 42],
          "permissions": <String>[],
        },
        {
          "userId": "u-1",
          "email": "a@b.c",
          "roles": <String>[],
          "permissions": ["post:create", 7],
        },
      ]) {
        final client = _clientWith((options) async => _json(body));

        await expectLater(
          () => client.account(accessToken: "access-1"),
          throwsA(
            isA<AccountApiException>()
                .having((e) => e.statusCode, "statusCode", isNull)
                .having((e) => e.message, "message", "malformed account info")
                .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.unexpected),
          ),
        );
      }
    });

    test("rejects a malformed token pair as a local parsing failure", () async {
      for (final body in [
        {"accessToken": 1, "refreshToken": "refresh-1", "expiresIn": 900},
        {"accessToken": "access-1", "expiresIn": 900},
        {"accessToken": "access-1", "refreshToken": "refresh-1", "expiresIn": "900"},
      ]) {
        final client = _clientWith((options) async => _json(body));

        await expectLater(
          () => client.login(email: "a@b.c", password: "pw"),
          throwsA(
            isA<AccountApiException>()
                .having((e) => e.statusCode, "statusCode", isNull)
                .having((e) => e.message, "message", "malformed token pair")
                .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.unexpected),
          ),
        );
      }
    });

    test("a null success body is a malformed boundary (1000)", () async {
      final client = _clientWith(
        (options) async => ResponseBody.fromString(
          "null",
          200,
          headers: {
            Headers.contentTypeHeader: ["application/json"],
          },
        ),
      );

      await expectLater(
        () => client.verifyEmail(email: "a@b.c", code: "123456"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.statusCode, "statusCode", isNull)
              .having((e) => e.message, "message", "empty response body")
              .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.unexpected),
        ),
      );
    });

    test("logout posts the refresh token", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json({"ok": true});
      });

      await client.logout(refreshToken: "refresh-1");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/logout");
      expect(captured?.data, {"refreshToken": "refresh-1"});
    });

    test("resetPasswordConfirm posts email, code and new password", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json(_pair);
      });

      await client.resetPasswordConfirm(email: "a@b.c", code: "123456", newPassword: "new-secret");

      expect(captured?.path, "https://api.efa-tech.dev/platform/auth/reset-password/confirm");
      expect(captured?.data, {"email": "a@b.c", "code": "123456", "newPassword": "new-secret"});
    });

    test("a custom origin replaces the production base", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json(_pair);
      }, origin: "https://efa-platform-api-preview.example.workers.dev");

      await client.login(email: "a@b.c", password: "pw");

      expect(
        captured?.path,
        "https://efa-platform-api-preview.example.workers.dev/platform/auth/login",
      );
    });

    test(
      "the Cloudflare Access service token is sent as the Client-Id/-Secret header pair",
      () async {
        RequestOptions? captured;
        final client = _clientWith(
          (options) async {
            captured = options;
            return _json(_pair);
          },
          cfAccessClientId: "cf-id-1.access",
          cfAccessClientSecret: "cf-secret-1",
        );

        await client.login(email: "a@b.c", password: "pw");

        expect(captured?.headers["CF-Access-Client-Id"], "cf-id-1.access");
        expect(captured?.headers["CF-Access-Client-Secret"], "cf-secret-1");
      },
    );

    test("an incomplete Cloudflare Access service token sends no headers", () async {
      RequestOptions? captured;
      final client = _clientWith((options) async {
        captured = options;
        return _json(_pair);
      }, cfAccessClientId: "cf-id-1.access");

      await client.login(email: "a@b.c", password: "pw");

      expect(captured?.headers["CF-Access-Client-Id"], isNull);
      expect(captured?.headers["CF-Access-Client-Secret"], isNull);
    });
  });

  group("errors", () {
    test("legacy auth mapping preserves numeric identities and required attributes", () {
      final cases = {
        "invalid_credentials": ErrorIds.platformAccountInvalidCredentials,
        "rate_limited": ErrorIds.platformAccountRateLimited,
        "bad_request": ErrorIds.platformAccountBadRequest,
        "email_taken": ErrorIds.platformAccountEmailTaken,
        "already_verified": ErrorIds.platformAccountAlreadyVerified,
        "email_unverified": ErrorIds.platformAccountEmailUnverified,
        "otp_invalid": ErrorIds.platformAccountOtpInvalid,
        "otp_expired": ErrorIds.platformAccountOtpExpired,
        "invalid_refresh_token": ErrorIds.platformAccountRefreshTokenInvalid,
        "invalid_access_token": ErrorIds.platformAccountAccessTokenInvalid,
        "stale_access_token": ErrorIds.platformAccountAccessTokenStale,
        "deregister_invalid_credentials": ErrorIds.platformAccountDeregisterInvalidCredentials,
        "forbidden": ErrorIds.platformAccountPermissionDenied,
      };
      for (final entry in cases.entries) {
        final envelope = decodePlatformErrorEnvelope({"error": entry.key}, enrichLegacyAuth: true);
        expect(envelope?.errorInfo?.id, entry.value, reason: entry.key);
      }
      final unknown = decodePlatformErrorEnvelope(
        {
          "error": "rate_limited",
          "error_id": 4294967295,
          "tag": "future.error",
          "attributes": {"retry_after_seconds": 99},
        },
        enrichLegacyAuth: true,
        retryAfterSec: 42,
      );
      expect(unknown?.errorInfo?.id, 4294967295);
      expect(unknown?.errorInfo?.attributes, {"retry_after_seconds": 99});
      expect(
        decodePlatformErrorEnvelope({"error": "future_error"}, enrichLegacyAuth: true)?.errorInfo,
        isNull,
      );
    });

    test("legacy ambiguous auth codes use the request endpoint", () async {
      final invalidToken = _clientWith((options) async => _json({"error": "invalid_token"}, 401));
      await expectLater(
        () => invalidToken.refresh(refreshToken: "dead"),
        throwsA(
          isA<AccountApiException>().having(
            (e) => e.errorInfo?.id,
            "errorInfo.id",
            ErrorIds.platformAccountRefreshTokenInvalid,
          ),
        ),
      );
      await expectLater(
        () => invalidToken.account(accessToken: "dead"),
        throwsA(
          isA<AccountApiException>().having(
            (e) => e.errorInfo?.id,
            "errorInfo.id",
            ErrorIds.platformAccountAccessTokenInvalid,
          ),
        ),
      );
      final credentials = _clientWith(
        (options) async => _json({"error": "invalid_credentials"}, 401),
      );
      await expectLater(
        () => credentials.deregister(accessToken: "token", password: "wrong"),
        throwsA(
          isA<AccountApiException>().having(
            (e) => e.errorInfo?.id,
            "errorInfo.id",
            ErrorIds.platformAccountDeregisterInvalidCredentials,
          ),
        ),
      );
    });

    test("the legacy invalid_credentials code is enriched with its ErrorID", () async {
      final client = _clientWith(
        (options) async =>
            _json({"error": "invalid_credentials", "message": "invalid email or password"}, 401),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "wrong"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.statusCode, "statusCode", 401)
              .having((e) => e.code, "code", "invalid_credentials")
              .having((e) => e.message, "message", "invalid email or password")
              .having(
                (e) => e.errorInfo?.id,
                "errorInfo.id",
                ErrorIds.platformAccountInvalidCredentials,
              ),
        ),
      );
    });

    test("legacy rate_limited uses Retry-After in the required registry attribute", () async {
      final client = _clientWith(
        (options) async => _json(
          {"error": "rate_limited", "message": "too many requests"},
          429,
          {
            "retry-after": ["42"],
          },
        ),
      );

      await expectLater(
        () => client.signup(email: "a@b.c", password: "pw"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.platformAccountRateLimited)
              .having(
                (e) => e.errorInfo?.attributes["retry_after_seconds"],
                "retry_after_seconds",
                42,
              ),
        ),
      );
    });

    test("legacy forbidden code supplies the required action attribute", () async {
      final client = _clientWith(
        (options) async => _json({"error": "forbidden", "message": "forbidden"}, 403),
      );

      await expectLater(
        () => client.signup(email: "a@b.c", password: "pw"),
        throwsA(
          isA<AccountApiException>()
              .having(
                (e) => e.errorInfo?.id,
                "errorInfo.id",
                ErrorIds.platformAccountPermissionDenied,
              )
              .having((e) => e.errorInfo?.attributes["action"], "action", "unknown"),
        ),
      );
    });

    test("decodes the canonical ErrorInfo envelope", () async {
      final client = _clientWith(
        (options) async => _json({
          "error": {
            "id": ErrorIds.platformAccountInvalidCredentials,
            "tag": "platform.account.invalid-credentials",
            "attributes": <String, Object?>{},
          },
        }, 401),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "wrong"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.statusCode, "statusCode", 401)
              .having((e) => e.code, "code", isNull)
              .having(
                (e) => e.errorInfo?.id,
                "errorInfo.id",
                ErrorIds.platformAccountInvalidCredentials,
              )
              .having(
                (e) => e.errorInfo?.tag,
                "errorInfo.tag",
                "platform.account.invalid-credentials",
              ),
        ),
      );
    });

    test("the numeric ID wins over a conflicting tag", () async {
      final client = _clientWith(
        (options) async => _json({
          "error": {
            "id": ErrorIds.platformAccountInvalidCredentials,
            "tag": "fit.import.unknown-type",
          },
        }, 401),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "wrong"),
        throwsA(
          isA<AccountApiException>().having(
            (e) => e.errorInfo?.definition?.slug,
            "errorInfo.definition.slug",
            "platform-account-invalid-credentials",
          ),
        ),
      );
    });

    test("preserves unknown IDs and attributes", () async {
      final client = _clientWith(
        (options) async => _json({
          "error": {
            "id": 4294967295,
            "tag": "future.unknown",
            "attributes": {"detail": "x", "count": 2},
          },
        }, 500),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "pw"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.errorInfo?.id, "errorInfo.id", 4294967295)
              .having((e) => e.errorInfo?.tag, "errorInfo.tag", "future.unknown")
              .having((e) => e.errorInfo?.attributes, "attributes", {"detail": "x", "count": 2})
              .having((e) => e.errorInfo?.definition, "errorInfo.definition", isNull),
        ),
      );
    });

    test("an undecodable error body is a malformed boundary (1000)", () async {
      final client = _clientWith(
        (options) async => ResponseBody.fromString(
          "<html>Bad Gateway</html>",
          502,
          headers: {
            Headers.contentTypeHeader: ["text/html"],
          },
        ),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "pw"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.statusCode, "statusCode", 502)
              .having((e) => e.code, "code", isNull)
              .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.unexpected),
        ),
      );
    });

    test("connection failures map to the network-unavailable ErrorInfo (1001)", () async {
      final client = _clientWith(
        (options) async => throw DioException(
          requestOptions: options,
          error: const HandshakeException("Connection terminated during handshake"),
        ),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "pw"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.statusCode, "statusCode", isNull)
              .having((e) => e.code, "code", isNull)
              .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.networkUnavailable)
              .having(
                (e) => e.message,
                "message",
                contains("Connection terminated during handshake"),
              ),
        ),
      );
    });

    test("429 captures the Retry-After header", () async {
      final client = _clientWith(
        (options) async => _json(
          {
            "error": "rate_limited",
            "message": "too many requests",
            "error_id": ErrorIds.platformAccountRateLimited,
            "tag": "platform.account.rate-limited",
            "attributes": {"retry_after_seconds": 42},
          },
          429,
          {
            "retry-after": ["42"],
          },
        ),
      );

      await expectLater(
        () => client.signup(email: "a@b.c", password: "pw"),
        throwsA(
          isA<AccountApiException>()
              .having((e) => e.statusCode, "statusCode", 429)
              .having((e) => e.code, "code", "rate_limited")
              .having((e) => e.retryAfterSec, "retryAfterSec", 42)
              .having((e) => e.errorInfo?.id, "errorInfo.id", ErrorIds.platformAccountRateLimited)
              .having(
                (e) => e.errorInfo?.attributes["retry_after_seconds"],
                "retry_after_seconds",
                42,
              ),
        ),
      );
    });

    test("email_unverified is exposed for the login redirect", () async {
      final client = _clientWith(
        (options) async =>
            _json({"error": "email_unverified", "message": "email address is not verified"}, 403),
      );

      await expectLater(
        () => client.login(email: "a@b.c", password: "pw"),
        throwsA(isA<AccountApiException>().having((e) => e.isEmailUnverified, "", isTrue)),
      );
    });
  });

  group("decodeJwtSubject", () {
    String jwt(Map<String, dynamic> payload) {
      String segment(Object value) => base64Url.encode(utf8.encode(jsonEncode(value)));
      return "${segment({"alg": "HS256", "typ": "JWT"})}.${segment(payload)}.sig";
    }

    test("extracts the sub claim", () {
      expect(decodeJwtSubject(jwt({"sub": "user-1", "tv": 0})), "user-1");
    });

    test("extracts the sub claim from unpadded base64url segments", () {
      final unpadded = jwt({"sub": "user-1", "tv": 0}).replaceAll("=", "");
      expect(unpadded.contains("="), isFalse);
      expect(decodeJwtSubject(unpadded), "user-1");
    });

    test("returns null for malformed tokens", () {
      expect(decodeJwtSubject("not-a-jwt"), isNull);
      expect(decodeJwtSubject(jwt({"tv": 0})), isNull);
    });
  });
}
