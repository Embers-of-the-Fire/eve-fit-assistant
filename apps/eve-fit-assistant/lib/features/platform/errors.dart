import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/efa_platform_client.dart";

/// Converts a platform API failure to its registered identity, keeping the
/// original ID (including unknown future IDs) whenever the server supplied it.
ErrorInfo platformErrorInfo(Object error) => switch (error) {
  PlatformApiException(errorInfo: final info?) => info,
  PlatformApiException(statusCode: null) => Errors.networkUnavailable(),
  _ => Errors.unexpected(),
};
