import "package:dio/dio.dart";
import "package:efa_error/efa_error.dart";

abstract final class ReportErrors {
  static const responseInvalid = ErrorInfo(id: 24026, tag: "report.response-invalid");
  static const openLink = ErrorInfo(id: 24027, tag: "report.open-link-failed");
  static const copyContact = ErrorInfo(id: 24028, tag: "report.copy-contact-failed");
  static const documentMissing = ErrorInfo(id: 24029, tag: "manual.feedback-document-missing");

  static ErrorInfo fromCause(Object cause) {
    if (cause is ErrorInfo) return cause;
    if (cause is ReportApiException) return cause.error;
    if (cause is! DioException) return responseInvalid;
    final body = cause.response?.data;
    final registered = ErrorInfo.tryParse(body);
    if (registered != null) return registered;
    if (body is Map) {
      // Compatibility with the issue-redirect worker before numeric envelopes.
      final legacy = switch (body["error"]) {
        "Invalid JSON body" => const ErrorInfo(id: 33001, tag: "issue.redirect.invalid-json"),
        "Validation failed" => const ErrorInfo(id: 33002, tag: "issue.redirect.validation-failed"),
        "Server misconfigured" => const ErrorInfo(id: 33003, tag: "issue.redirect.misconfigured"),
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
    if (cause.error is FormatException || cause.error is TypeError) return responseInvalid;
    return Errors.unexpected();
  }
}

class ReportApiException implements Exception {
  const ReportApiException(this.error);

  final ErrorInfo error;

  @override
  String toString() => error.toString();
}
