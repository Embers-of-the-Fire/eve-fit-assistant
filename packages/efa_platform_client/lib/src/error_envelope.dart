import "dart:convert";
import "dart:typed_data";

import "package:efa_error/efa_error.dart";

/// The decoded platform error envelope: the legacy `{error, message}` pair
/// plus the typed [ErrorInfo] when the service supplied a canonical
/// (`{error: {id, tag, attributes}}`) or additive (`{error: code, message,
/// error_id, tag, attributes}`) envelope. Package-internal: shared by the
/// auth and platform clients for common envelope decoding; legacy auth-code
/// enrichment is opt-in for auth requests only.
typedef PlatformErrorEnvelope = ({String? error, String? message, ErrorInfo? errorInfo});

/// Decodes a platform error response body. Accepts a decoded JSON object, a
/// JSON string, or raw bytes; returns null when the body is not a JSON
/// object at all. Legacy extraction and [ErrorInfo] decoding are
/// independent: a malformed typed payload never suppresses the legacy
/// diagnostics, and known legacy auth codes are enriched centrally.
PlatformErrorEnvelope? decodePlatformErrorEnvelope(
  Object? data, {
  int? retryAfterSec,
  bool enrichLegacyAuth = false,
  String? authPath,
}) {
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
  final legacyError = json["error"];
  final legacyMessage = json["message"];
  final code = legacyError is String ? legacyError : null;
  return (
    error: code,
    message: legacyMessage is String ? legacyMessage : null,
    errorInfo:
        ErrorInfo.tryParse(json) ??
        (enrichLegacyAuth ? _legacyAccountError(code, retryAfterSec, authPath) : null),
  );
}

/// Compatibility enrichment for legacy platform-auth codes. Numeric payloads
/// always win; unknown legacy codes remain legacy-only.
ErrorInfo? _legacyAccountError(String? code, int? retryAfterSec, String? authPath) =>
    switch (code) {
      "invalid_credentials" when authPath?.endsWith("/deregister") ?? false =>
        Errors.platformAccountDeregisterInvalidCredentials(),
      "invalid_credentials" => Errors.platformAccountInvalidCredentials(),
      "rate_limited" => Errors.platformAccountRateLimited(retryAfterSeconds: retryAfterSec ?? 0),
      "bad_request" => Errors.platformAccountBadRequest(),
      "email_taken" => Errors.platformAccountEmailTaken(),
      "already_verified" => Errors.platformAccountAlreadyVerified(),
      "email_unverified" => Errors.platformAccountEmailUnverified(),
      "otp_invalid" => Errors.platformAccountOtpInvalid(),
      "otp_expired" => Errors.platformAccountOtpExpired(),
      "invalid_token" when authPath?.endsWith("/refresh") ?? false =>
        Errors.platformAccountRefreshTokenInvalid(),
      "invalid_token" => Errors.platformAccountAccessTokenInvalid(),
      "invalid_refresh_token" => Errors.platformAccountRefreshTokenInvalid(),
      "invalid_access_token" => Errors.platformAccountAccessTokenInvalid(),
      "stale_access_token" => Errors.platformAccountAccessTokenStale(),
      "deregister_invalid_credentials" => Errors.platformAccountDeregisterInvalidCredentials(),
      "forbidden" => Errors.platformAccountPermissionDenied(action: "unknown"),
      _ => null,
    };

/// Resolves the [ErrorInfo] for a failed request: the envelope's own payload
/// when the service supplied one (unknown IDs and attributes preserved);
/// [Errors.networkUnavailable] (1001) when the request never produced a
/// response (transport failure); [Errors.unexpected] (1000) when a response
/// arrived but carried no decodable envelope (malformed boundary). Known
/// legacy platform-auth codes are enriched centrally; unknown legacy
/// codes remain without an ErrorInfo.
ErrorInfo? resolveBoundaryErrorInfo({required bool hasResponse, PlatformErrorEnvelope? envelope}) {
  if (!hasResponse) return Errors.networkUnavailable();
  final info = envelope?.errorInfo;
  if (info != null) return info;
  if ((envelope?.error ?? envelope?.message) != null) return null;
  return Errors.unexpected();
}
