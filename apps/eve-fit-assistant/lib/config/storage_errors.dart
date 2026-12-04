import "package:efa_error/efa_error.dart";

/// Numeric identities from docs/errors, awaiting central binding generation.
abstract final class StorageErrors {
  static const rootConflict = ErrorInfo(id: 24001, tag: "app.storage.root-conflict");
  static const rootMoveFailed = ErrorInfo(id: 24002, tag: "app.storage.root-move-failed");
  static const rootPreferenceFailed = ErrorInfo(
    id: 24003,
    tag: "app.storage.root-preference-failed",
  );
  static const descriptionLinkFailed = ErrorInfo(id: 24006, tag: "app.description.link-failed");
  static const descriptionItemFailed = ErrorInfo(id: 24007, tag: "app.description.item-failed");
  static const resetFailed = ErrorInfo(id: 24008, tag: "app.storage.reset-failed");
}
