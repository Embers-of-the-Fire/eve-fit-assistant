import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";

import "package:efa_platform_client/src/dio_options.dart";
import "package:efa_platform_client/src/error_envelope.dart";

const String _authBasePath = "/platform/auth";

/// A token pair issued by the auth API (`login`, `verify-email`, `refresh`,
/// `reset-password/confirm`).
class AuthTokenPair {
  const AuthTokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  /// Validates every field eagerly: a malformed pair would otherwise slip
  /// through as a late cast failure (mirrors the TypeScript client's
  /// contract).
  factory AuthTokenPair.fromJson(Map<String, dynamic> json) {
    final accessToken = json["accessToken"];
    final refreshToken = json["refreshToken"];
    final expiresIn = json["expiresIn"];
    if (accessToken is! String || refreshToken is! String || expiresIn is! int) {
      throw AccountApiException(null, null, "malformed token pair", null, Errors.unexpected());
    }
    return AuthTokenPair(
      accessToken: accessToken,
      refreshToken: refreshToken,
      expiresIn: expiresIn,
    );
  }

  final String accessToken;
  final String refreshToken;

  /// Access-token lifetime in seconds from issuance.
  final int expiresIn;
}

/// Account record returned by the auth API's `POST /account` endpoint:
/// identity plus the account's placeholder ACL roles and their resolved
/// permission tokens (schema and roles: `packages/efa_acl`).
class PlatformAccountInfo {
  const PlatformAccountInfo({
    required this.userId,
    required this.email,
    required this.roles,
    required this.permissions,
  });

  /// Validates every entry eagerly: a malformed role or permission would
  /// otherwise slip through a lazy `cast<String>()` view and throw only when
  /// a consumer reads it (mirrors the TypeScript client's contract).
  factory PlatformAccountInfo.fromJson(Map<String, dynamic> json) {
    final userId = json["userId"];
    final email = json["email"];
    final roles = json["roles"];
    final permissions = json["permissions"];
    if (userId is! String ||
        email is! String ||
        roles is! List<dynamic> ||
        !roles.every((role) => role is String) ||
        permissions is! List<dynamic> ||
        !permissions.every((token) => token is String)) {
      throw AccountApiException(null, null, "malformed account info", null, Errors.unexpected());
    }
    return PlatformAccountInfo(
      userId: userId,
      email: email,
      roles: List<String>.from(roles),
      permissions: List<String>.from(permissions),
    );
  }

  final String userId;
  final String email;

  /// The account's ACL role names (source of truth: `users.acl_roles`).
  final List<String> roles;

  /// The roles' resolved ACL tokens (`{domain}:{action}[:{qualifier}]`).
  final List<String> permissions;
}

/// HTTP failure from the auth API.
///
/// [errorInfo] is the primary payload: it is decoded from the response's
/// canonical (`{error: {id, tag, attributes}}`) or additive (`{error: code,
/// message, error_id, tag, attributes}`) envelope with unknown IDs and
/// attributes preserved; a transport failure carries
/// [ErrorIds.networkUnavailable] (1001) and a malformed/unexpected boundary
/// response [ErrorIds.unexpected] (1000). [code] is the legacy envelope code
/// (`invalid_credentials`, `otp_invalid`, `email_taken`, ...) and [message]
/// the legacy diagnostic text, kept for temporary legacy-only responses;
/// they are not the authoritative localized UI copy.
class AccountApiException implements Exception {
  const AccountApiException(
    this.statusCode, [
    this.code,
    this.message,
    this.retryAfterSec,
    this.errorInfo,
  ]);

  final int? statusCode;
  final String? code;
  final String? message;

  /// Typed registry payload decoded from the response envelope; see the
  /// class doc for the transport/malformed boundary mapping.
  final ErrorInfo? errorInfo;

  /// Value of the `Retry-After` header on `429 rate_limited` responses.
  final int? retryAfterSec;

  /// Legacy compatibility predicate: dispatches on the HTTP status and the
  /// legacy envelope code only (never on tag or message). Kept for the
  /// session's refresh-rejected detection; new code should branch on
  /// [errorInfo]'s numeric ID instead.
  bool get isInvalidToken => statusCode == 401 || code == "invalid_token";

  /// Legacy compatibility predicate: dispatches on the legacy envelope code
  /// only (never on tag or message). Kept for the login redirect to the
  /// verification flow; new code should branch on [errorInfo]'s numeric ID
  /// instead.
  bool get isEmailUnverified => code == "email_unverified";

  @override
  String toString() =>
      "AccountApiException(${statusCode ?? "network"}"
      "${code == null ? "" : ", $code"}${message == null ? "" : ": $message"})";
}

/// Client for the platform's email+password auth API
/// (`worker/efa-platform-api`, `{origin}/platform/auth`).
///
/// All endpoints are POST with JSON bodies; errors follow the platform
/// envelope `{ "error": code, "message" }`. When a Cloudflare Access service
/// token is provided (both Client ID and Client Secret) it is sent as the
/// `CF-Access-Client-Id`/`CF-Access-Client-Secret` header pair so the request
/// can pass the Access gate protecting the preview environment.
/// Builds the interceptor that sends the Cloudflare Access service token as
/// the `CF-Access-Client-Id`/`CF-Access-Client-Secret` header pair so the
/// request can pass the Access gate protecting the preview environment.
/// Returns null when the pair is incomplete. An interceptor (not
/// BaseOptions) so injected test transports get the headers too.
Interceptor? cfAccessServiceTokenInterceptor(String? clientId, String? clientSecret) {
  final id = clientId ?? "";
  final secret = clientSecret ?? "";
  if (id.isEmpty || secret.isEmpty) return null;
  return InterceptorsWrapper(
    onRequest: (options, handler) {
      options.headers["CF-Access-Client-Id"] = id;
      options.headers["CF-Access-Client-Secret"] = secret;
      handler.next(options);
    },
  );
}

class AccountApiClient {
  AccountApiClient({
    required this.origin,
    String? cfAccessClientId,
    String? cfAccessClientSecret,
    Dio? dio,
  }) : _dio = dio ?? Dio(defaultBaseOptions()) {
    final interceptor = cfAccessServiceTokenInterceptor(cfAccessClientId, cfAccessClientSecret);
    if (interceptor != null) {
      _dio.interceptors.add(interceptor);
    }
  }

  final String origin;
  final Dio _dio;

  /// `POST /signup`: creates a pending user and sends the verification OTP.
  /// Repeating a signup for a pending address silently resends the code.
  Future<void> signup({required String email, required String password, String? locale}) =>
      _post("/signup", {"email": email, "password": password, "locale": ?locale});

  /// `POST /signup/resend`: resends the verification OTP for a pending
  /// address without requiring the password. Always 200 for unknown or
  /// active addresses (enumeration-safe); `429 rate_limited` while the
  /// 10-minute per-address resend cooldown is active.
  Future<void> signupResend({required String email, String? locale}) =>
      _post("/signup/resend", {"email": email, "locale": ?locale});

  /// `POST /verify-email`: activates a pending user and issues a token pair.
  Future<AuthTokenPair> verifyEmail({required String email, required String code}) async =>
      AuthTokenPair.fromJson(await _postJson("/verify-email", {"email": email, "code": code}));

  /// `POST /login`: issues a token pair; `403 email_unverified` when pending.
  Future<AuthTokenPair> login({required String email, required String password}) async =>
      AuthTokenPair.fromJson(await _postJson("/login", {"email": email, "password": password}));

  /// `POST /refresh`: rotates the session and returns the successor pair.
  Future<AuthTokenPair> refresh({required String refreshToken}) async =>
      AuthTokenPair.fromJson(await _postJson("/refresh", {"refreshToken": refreshToken}));

  /// `POST /logout`: revokes the session behind [refreshToken] (idempotent).
  Future<void> logout({required String refreshToken}) =>
      _post("/logout", {"refreshToken": refreshToken});

  /// `POST /deregister`: irreversibly anonymizes the account. Requires the
  /// current access token as Bearer plus the account password.
  Future<void> deregister({required String accessToken, required String password}) =>
      _post("/deregister", {"password": password}, bearer: accessToken);

  /// `POST /account`: identity plus the account's ACL roles and their
  /// resolved permission tokens. Requires the current access token as Bearer.
  Future<PlatformAccountInfo> account({required String accessToken}) async =>
      PlatformAccountInfo.fromJson(await _postJson("/account", const {}, bearer: accessToken));

  /// `POST /reset-password`: always 200; sends a reset OTP when the address
  /// belongs to an active account.
  Future<void> resetPassword({required String email, String? locale}) =>
      _post("/reset-password", {"email": email, "locale": ?locale});

  /// `POST /reset-password/confirm`: sets the new password, revokes all
  /// sessions, and issues a fresh token pair.
  Future<AuthTokenPair> resetPasswordConfirm({
    required String email,
    required String code,
    required String newPassword,
  }) async => AuthTokenPair.fromJson(
    await _postJson("/reset-password/confirm", {
      "email": email,
      "code": code,
      "newPassword": newPassword,
    }),
  );

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body, {
    String? bearer,
  }) async {
    final data = await _post(path, body, bearer: bearer);
    if (data == null) {
      throw AccountApiException(null, null, "empty response body", null, Errors.unexpected());
    }
    return data;
  }

  Future<Map<String, dynamic>?> _post(
    String path,
    Map<String, dynamic> body, {
    String? bearer,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        "$origin$_authBasePath$path",
        data: body,
        options: bearer == null ? null : Options(headers: {"Authorization": "Bearer $bearer"}),
      );
      final data = response.data;
      // A success body that is not a JSON object is as unusable as an empty
      // one; both read as a null envelope at the call sites.
      if (data is Map<String, dynamic>) return data;
      return null;
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Exception _mapDioException(DioException e) {
    final response = e.response;
    final retryAfter = int.tryParse(response?.headers.value("retry-after") ?? "");
    final envelope = decodePlatformErrorEnvelope(
      response?.data,
      retryAfterSec: retryAfter,
      enrichLegacyAuth: true,
      authPath: e.requestOptions.path,
    );
    return AccountApiException(
      response?.statusCode,
      envelope?.error,
      envelope?.message ?? e.message ?? e.error?.toString(),
      retryAfter,
      resolveBoundaryErrorInfo(hasResponse: response != null, envelope: envelope),
    );
  }
}
