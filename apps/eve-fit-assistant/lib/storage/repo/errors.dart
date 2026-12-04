import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/storage/repo/remote_catalog.dart";

/// User-safe failure plus operation control metadata.
final class RepoFailure {
  const RepoFailure({
    required this.error,
    this.canRetry = false,
    this.cancelled = false,
    this.requiresAppUpdate = false,
  });

  final ErrorInfo error;
  final bool canRetry;
  final bool cancelled;
  final bool requiresAppUpdate;
}

/// Repository boundary adapters and operation control metadata.
abstract final class RepoErrors {
  /// Maps actual transport failures to the shared network identity. Other
  /// catalog failures stay within this origin's registered meanings.
  static RepoFailure catalogFailure(CatalogError error) =>
      RepoFailure(error: error.error, canRetry: error.retryable, cancelled: error.cancelled);

  static RepoFailure failure(
    ErrorInfo error, {
    bool canRetry = false,
    bool cancelled = false,
    bool requiresAppUpdate = false,
  }) => RepoFailure(
    error: error,
    canRetry: canRetry,
    cancelled: cancelled,
    requiresAppUpdate: requiresAppUpdate,
  );
}
