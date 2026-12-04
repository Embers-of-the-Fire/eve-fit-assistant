import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/features/chat/errors.dart";
import "package:eve_fit_assistant/native/api/chat.dart";
import "package:eve_fit_assistant/native/api/error.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("native chat failures retain their numeric identity and safe attributes", () {
    for (final id in [
      ErrorIds.chatModelListingFailed,
      ErrorIds.chatModelListingConfigInvalid,
      ErrorIds.chatSessionConfigInvalid,
      ErrorIds.chatCompletionFailed,
      ErrorIds.chatStreamFailed,
    ]) {
      final info = chatErrorInfo(
        NativeError(
          id: id,
          tag: "diagnostic.tag",
          attributesJson: '{"provider":"openai","field":"api_key"}',
        ),
      );

      expect(info.id, id);
      expect(info.tag, "diagnostic.tag");
      expect(info.attributes, {"provider": "openai", "field": "api_key"});
      for (final locale in ["en", "zh"]) {
        expect(formatInlineError(info, locale: locale), startsWith("[${formatErrno(id)}] "));
        expect(resolveErrorContent(info, locale: locale).isFallback, isFalse);
      }
    }
  });

  test("structured stream errors use the same native conversion", () {
    const event = ChatStreamEvent.error(
      error: NativeError(
        id: ErrorIds.chatStreamFailed,
        tag: "chat.stream.failed",
        attributesJson: '{"provider":"anthropic"}',
      ),
    );
    final info = switch (event) {
      ChatStreamEvent_Error(:final error) => chatErrorInfo(error),
      _ => fail("expected a structured stream error"),
    };
    expect(info.id, ErrorIds.chatStreamFailed);
    expect(info.attributes, {"provider": "anthropic"});
  });

  test("unknown native IDs and attributes survive the presentation fallback", () {
    final info = chatErrorInfo(
      const NativeError(
        id: 4294967295,
        tag: "future.chat-failure",
        attributesJson: '{"future":true}',
      ),
    );

    expect(info.id, 4294967295);
    expect(info.tag, "future.chat-failure");
    expect(info.attributes, {"future": true});
    for (final locale in ["en", "zh"]) {
      expect(resolveErrorContent(info, locale: locale).isFallback, isTrue);
      expect(formatInlineError(info, locale: locale), startsWith("[E4294967295] "));
    }
  });

  test("malformed native attributes preserve the ID", () {
    final info = chatErrorInfo(
      const NativeError(
        id: ErrorIds.chatCompletionFailed,
        tag: "chat.completion.failed",
        attributesJson: "{invalid",
      ),
    );
    expect(info.id, ErrorIds.chatCompletionFailed);
    expect(info.attributes, isEmpty);
  });

  test("already converted model-list errors pass through unchanged", () {
    final info = Errors.chatModelListingFailed(provider: "deepseek");
    expect(chatErrorInfo(info), same(info));
  });

  test("unexpected exceptions show generic registry copy and retain no raw text", () {
    const diagnostic = "private provider response or secret";
    final info = chatErrorInfo(StateError(diagnostic));
    expect(info.id, ErrorIds.unexpected);
    expect(info.attributes, isEmpty);
    for (final locale in ["en", "zh"]) {
      expect(formatInlineError(info, locale: locale), isNot(contains(diagnostic)));
    }
  });
}
