import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/storage/repo/errors.dart";
import "package:eve_fit_assistant/storage/repo/repo_error.dart";

/// Preserves repository and release identities, including unknown server IDs.
/// Repository recovery metadata remains owned by the operation's caller.
ErrorInfo appUpdateCheckError(Object failure) => switch (failure) {
  ErrorInfo() => failure,
  RepoFailure(:final error) => error,
  RepoErrorInfo(:final error) => error,
  _ => Errors.unexpected(),
};
