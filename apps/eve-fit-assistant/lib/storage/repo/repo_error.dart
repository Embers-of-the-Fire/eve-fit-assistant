import "package:efa_error/efa_error.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "repo_error.freezed.dart";

/// A repository failure with explicit recovery metadata.
///
/// Raw causes are deliberately not part of this presentation value; callers
/// should log exception chains before constructing it.
@freezed
sealed class RepoError with _$RepoError {
  const factory RepoError({required ErrorInfo error, required bool canRetry}) = RepoErrorInfo;
}
