import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/native_error.dart";
import "package:eve_fit_assistant/native/api/error.dart" as native_error;
import "package:flutter_test/flutter_test.dart";

void main() {
  group("errorInfoFromNativeError", () {
    test("decodes the canonical attributes JSON payload", () {
      final info = errorInfoFromNativeError(
        const native_error.NativeError(
          id: ErrorIds.nativeEngineInitializationFailed,
          tag: "native.engine.initialization-failed",
          attributesJson: '{"source":"files"}',
        ),
      );

      expect(info.id, ErrorIds.nativeEngineInitializationFailed);
      expect(info.tag, "native.engine.initialization-failed");
      expect(info.attributes, {"source": "files"});
      expect(info.definition, isNotNull);
    });

    test("degrades to empty attributes on malformed JSON", () {
      final info = errorInfoFromNativeError(
        const native_error.NativeError(
          id: ErrorIds.nativeEngineInitializationFailed,
          tag: "native.engine.initialization-failed",
          attributesJson: "{not json",
        ),
      );

      expect(info.id, ErrorIds.nativeEngineInitializationFailed);
      expect(info.tag, "native.engine.initialization-failed");
      expect(info.attributes, isEmpty);
    });

    test("degrades to empty attributes when the payload is not an object", () {
      final info = errorInfoFromNativeError(
        const native_error.NativeError(
          id: ErrorIds.unexpected,
          tag: "common.unexpected",
          attributesJson: "[1,2]",
        ),
      );

      expect(info.attributes, isEmpty);
    });

    test("retains unknown IDs and stays renderable through the fallback", () {
      final info = errorInfoFromNativeError(
        const native_error.NativeError(id: 4294967295, tag: "future.unknown", attributesJson: "{}"),
      );

      expect(info.id, 4294967295);
      expect(info.tag, "future.unknown");
      expect(info.attributes, isEmpty);
      expect(info.definition, isNull);

      final content = resolveErrorContent(info);
      expect(content.isFallback, isTrue);
      expect(formatInlineError(info), startsWith("[E4294967295] "));
    });
  });
}
