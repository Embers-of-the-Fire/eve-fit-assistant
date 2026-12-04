import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";

/// Keeps a downstream identity while registering failures at the character boundary.
Future<T> characterOperation<T>(ErrorInfo fallback, Future<T> Function() operation) async {
  try {
    return await operation();
  } on Object catch (cause, stackTrace) {
    error("Character operation failed", error: cause, stackTrace: stackTrace);
    Error.throwWithStackTrace(cause is ErrorInfo ? cause : fallback, stackTrace);
  }
}
