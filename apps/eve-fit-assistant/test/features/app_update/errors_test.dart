import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/features/app_update/errors.dart";
import "package:eve_fit_assistant/storage/repo/errors.dart";
import "package:eve_fit_assistant/storage/repo/repo_error.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("structured update-check IDs and unknown IDs pass through unchanged", () {
    const unknown = ErrorInfo(id: 4294967295, tag: "future.release");
    expect(appUpdateCheckError(unknown), same(unknown));
    expect(appUpdateCheckError(const RepoFailure(error: unknown, canRetry: true)), same(unknown));
    expect(appUpdateCheckError(const RepoError(error: unknown, canRetry: true)), same(unknown));
    expect(
      formatInlineError(appUpdateCheckError(unknown), locale: "zh"),
      startsWith("[E4294967295] "),
    );
  });

  test("repository errors preserve identity and recovery metadata", () {
    final info = Errors.appUpdateCheckFailed();
    final failure = RepoError(error: info, canRetry: false);
    expect(appUpdateCheckError(failure), same(info));
    expect(failure.canRetry, isFalse);
    final version = Errors.appUpdateVersionInvalid();
    expect(appUpdateCheckError(version), same(version));
    expect(resolveErrorContent(version, locale: "zh").isFallback, isFalse);
  });

  test("unexpected failures use generic content and keep diagnostics out of UI", () {
    final info = appUpdateCheckError(StateError("private diagnostic"));
    expect(info.id, ErrorIds.unexpected);
    expect(formatInlineError(info), isNot(contains("private")));
  });
}
