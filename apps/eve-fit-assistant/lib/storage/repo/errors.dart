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

/// Error identities owned by the repository and data-update boundaries.
abstract final class RepoErrors {
  static const channelCatalogInvalid = ErrorInfo(
    id: 22001,
    tag: "app.storage.channel-catalog-invalid",
  );
  static const channelCatalogMissing = ErrorInfo(
    id: 22002,
    tag: "app.storage.channel-catalog-missing",
  );
  static const channelCatalogWriteFailed = ErrorInfo(
    id: 22003,
    tag: "app.storage.channel-catalog-write-failed",
  );
  static const checkoutNotFound = ErrorInfo(id: 22010, tag: "app.storage.checkout-not-found");
  static const checkoutServerUnavailable = ErrorInfo(
    id: 22011,
    tag: "app.storage.checkout-server-unavailable",
  );
  static const checkoutHistoryUnavailable = ErrorInfo(
    id: 22012,
    tag: "app.storage.checkout-history-unavailable",
  );
  static const checkoutUpdateDataUnavailable = ErrorInfo(
    id: 22013,
    tag: "app.storage.checkout-update-data-unavailable",
  );
  static const checkoutUpdateDownloadFailed = ErrorInfo(
    id: 22014,
    tag: "app.storage.checkout-update-download-failed",
  );
  static const checkoutResourceIndexInvalid = ErrorInfo(
    id: 22015,
    tag: "app.storage.checkout-resource-index-invalid",
  );
  static const repositoryRegistryCorrupt = ErrorInfo(
    id: 22016,
    tag: "app.storage.repository-registry-corrupt",
  );
  static const repositoryInitializationFailed = ErrorInfo(
    id: 22017,
    tag: "app.storage.repository-initialization-failed",
  );
  static const releaseIndexInvalid = ErrorInfo(id: 22018, tag: "app.storage.release-index-invalid");
  static const schemaWriteFailed = ErrorInfo(
    id: 22019,
    tag: "app.storage.repository-schema-write-failed",
  );
  static const clearFailed = ErrorInfo(id: 22020, tag: "app.storage.repository-clear-failed");
  static const migrationFailed = ErrorInfo(
    id: 22021,
    tag: "app.storage.repository-migration-failed",
  );

  /// Maps actual transport failures to the shared network identity. Other
  /// catalog failures stay within this origin's registered meanings.
  static RepoFailure catalogFailure(CatalogError error) =>
      RepoFailure(error: error.error, canRetry: error.retryable, cancelled: error.cancelled);

  static ErrorInfo catalog(CatalogError error) => error.error;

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
