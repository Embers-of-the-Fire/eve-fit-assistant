import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/features/chat/chat_controller.dart";
import "package:eve_fit_assistant/storage/chat/models.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("failed turn state keeps structured identity and retry text through copyWith", () {
    const info = ErrorInfo(
      id: 4294967295,
      tag: "future.chat-failure",
      attributes: {"provider": "future"},
    );
    const conversation = ChatConversation(
      id: "conversation",
      title: "Test",
      model: "model",
      createdAt: 1,
      updatedAt: 1,
    );
    const state = ChatState(
      conversation: conversation,
      error: info,
      failedText: "Retry this message",
    );

    final sending = state.copyWith(sending: true);
    expect(sending.error, same(info));
    expect(sending.failedText, "Retry this message");
    expect(sending.conversation, same(conversation));

    final cleared = state.copyWith(error: null, failedText: null);
    expect(cleared.error, isNull);
    expect(cleared.failedText, isNull);
    expect(cleared.conversation, same(conversation));
    expect(cleared.sending, isFalse);
  });
}
