import "package:efa_error/efa_error.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("optional attributes can be omitted or supplied", () {
    expect(Errors.fitImportFormatError().attributes, isEmpty);
    expect(Errors.fitImportFormatError(line: 12).attributes, {"line": 12});
  });

  test("typed attributes interpolate central bilingual content", () {
    final error = Errors.fitImportUnknownType(typeName: "Unknown module");

    expect(error.id, ErrorIds.fitImportUnknownType);
    expect(error.definition?.tag, "fit.import.unknown-type");
    expect(resolveErrorContent(error).short, contains("Unknown module"));
    expect(
      resolveErrorContent(error, locale: "zh").short,
      contains("Unknown module"),
    );
  });

  test("errno and inline messages preserve the unpadded numeric ID", () {
    final error = Errors.fitImportUnknownType(typeName: "Unknown module");
    const unknown = ErrorInfo(id: 4294967295, tag: "future.unknown");

    expect(formatErrno(ErrorIds.unexpected), "E1000");
    expect(formatErrno(ErrorIds.fitImportUnknownType), "E12002");
    expect(formatInlineError(error), startsWith("[E12002] The fit contains"));
    expect(formatInlineError(unknown), startsWith("[E4294967295] "));
  });

  test("unknown IDs use fallback content without losing the original ID", () {
    const error = ErrorInfo(id: 4294967295, tag: "future.unknown");

    final resolved = resolveErrorContent(error);

    expect(resolved.isFallback, isTrue);
    expect(resolved.error.id, 4294967295);
    expect(resolved.definition.id, ErrorIds.unexpected);
  });

  test("canonical and additive service envelopes decode identically", () {
    final canonical = ErrorInfo.tryParse(
      Errors.platformAccountRateLimited(retryAfterSeconds: 30).toEnvelope(),
    );
    final additive = ErrorInfo.tryParse({
      "error": "rate_limited",
      "message": "too many requests",
      "error_id": ErrorIds.platformAccountRateLimited,
      "tag": "platform.account.rate-limited",
      "attributes": {"retry_after_seconds": 30},
    });

    expect(canonical?.attributes, {"retry_after_seconds": 30});
    expect(additive?.id, ErrorIds.platformAccountRateLimited);
    expect(resolveErrorContent(additive!).short, contains("30 seconds"));
  });

  test("ID is authoritative when a tag differs", () {
    const error = ErrorInfo(
      id: ErrorIds.fitImportFormatError,
      tag: "duplicate.tag",
    );
    expect(error.definition?.slug, "fit-import-format-error");
  });
}
