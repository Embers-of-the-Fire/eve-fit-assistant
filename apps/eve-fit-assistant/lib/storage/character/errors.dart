import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";

abstract final class CharacterErrors {
  static const load = ErrorInfo(id: 24021, tag: "character.load-failed");
  static const save = ErrorInfo(id: 24022, tag: "character.save-failed");
  static const create = ErrorInfo(id: 24023, tag: "character.create-failed");
  static const clone = ErrorInfo(id: 24024, tag: "character.clone-failed");
  static const delete = ErrorInfo(id: 24025, tag: "character.delete-failed");
}

/// Keeps a downstream identity while registering failures at the character boundary.
Future<T> characterOperation<T>(ErrorInfo fallback, Future<T> Function() operation) async {
  try {
    return await operation();
  } on Object catch (cause, stackTrace) {
    error("Character operation failed", error: cause, stackTrace: stackTrace);
    Error.throwWithStackTrace(cause is ErrorInfo ? cause : fallback, stackTrace);
  }
}
