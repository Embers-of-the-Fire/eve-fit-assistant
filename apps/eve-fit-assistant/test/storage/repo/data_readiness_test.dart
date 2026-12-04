import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("readiness failures preserve unknown identity and default retry control", () {
    const info = ErrorInfo(id: 4294967295, tag: "future.collection");
    const state = DataReadinessState.error(error: info);
    final failure = state as DataReadinessError;
    expect(failure.error, same(info));
    expect(failure.canRetry, isTrue);
  });

  test("readiness failure can explicitly disable retry", () {
    final state = DataReadinessState.error(error: Errors.unexpected(), canRetry: false);
    expect((state as DataReadinessError).canRetry, isFalse);
  });
}
