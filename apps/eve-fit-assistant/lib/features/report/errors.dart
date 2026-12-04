import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";

abstract final class ReportErrors {
  static ErrorInfo fromCause(Object cause) {
    if (cause is ErrorInfo) return cause;
    if (cause is ReportApiException) return cause.error;
    if (cause is! DioException) return Errors.reportResponseInvalid();
    final body = cause.response?.data;
    final registered = ErrorInfo.tryParse(body);
    if (registered != null) return registered;
    if (body is Map) {
      // Compatibility with the issue-redirect worker before numeric envelopes.
      final legacy = switch (body["error"]) {
        "Invalid JSON body" => Errors.issueRedirectInvalidJson(),
        "Validation failed" => Errors.issueRedirectValidationFailed(),
        "Server misconfigured" => Errors.issueRedirectMisconfigured(),
        _ => null,
      };
      if (legacy != null) return legacy;
    }
    if (cause.response == null &&
        (cause.type == DioExceptionType.connectionTimeout ||
            cause.type == DioExceptionType.sendTimeout ||
            cause.type == DioExceptionType.receiveTimeout ||
            cause.type == DioExceptionType.connectionError)) {
      return Errors.networkUnavailable();
    }
    if (cause.error is FormatException || cause.error is TypeError) {
      return Errors.reportResponseInvalid();
    }
    return Errors.unexpected();
  }
}

class ReportApiException implements Exception {
  const ReportApiException(this.error);

  final ErrorInfo error;

  @override
  String toString() => error.toString();
}
