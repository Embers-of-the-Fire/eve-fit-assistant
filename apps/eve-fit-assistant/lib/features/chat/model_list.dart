import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/chat/api_key_store.dart";
import "package:eve_fit_assistant/features/chat/errors.dart";
import "package:eve_fit_assistant/features/chat/provider.dart";
import "package:eve_fit_assistant/native/api/chat.dart" as native_chat;
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/foundation.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Minimum interval between model-list fetches, shared by every fetch entry
/// point (settings tile, chat model picker) to avoid hammering the endpoint.
const Duration chatModelListFetchCooldown = Duration(seconds: 30);

DateTime? _lastFetchTime;

/// Remaining cooldown before the next model-list fetch is allowed.
Duration modelListFetchCooldownRemaining([DateTime? now]) {
  final last = _lastFetchTime;
  if (last == null) return Duration.zero;
  final remaining = chatModelListFetchCooldown - (now ?? DateTime.now()).difference(last);
  return remaining.isNegative ? Duration.zero : remaining;
}

@visibleForTesting
set debugModelListLastFetchTime(DateTime? value) => _lastFetchTime = value;

/// Fetches the active provider's model list and persists it as the
/// predefined model choices of that provider's connection.
Future<List<AiChatModel>> refreshAvailableModels(WidgetRef ref) async {
  final apiKey = await ref.read(aiChatApiKeyProvider.future);
  final aiChat = ref.read(appSettingServiceProvider).aiChat;
  // Missing credentials fail native validation without consuming the cooldown.
  if (apiKey != null && apiKey.trim().isNotEmpty) {
    _lastFetchTime = DateTime.now();
  }
  final List<AiChatModel> models;
  try {
    final fetched = await native_chat.listAvailableModels(
      provider: toNativeChatProvider(aiChat.provider),
      apiKey: apiKey ?? "",
      baseUrl: aiChat.baseUrl,
      proxy: chatProxyRoutingFor(aiChat.provider, aiChat.baseUrl),
    );
    models = [for (final m in fetched) AiChatModel(id: m.id, ownedBy: m.ownedBy)];
  } on Object catch (e, st) {
    error("chat: failed to fetch model list from ${aiChat.baseUrl}", error: e, stackTrace: st);
    throw chatErrorInfo(e);
  }
  ref
      .read(appSettingServiceProvider.notifier)
      .update(
        (s) => s.copyWith(
          aiChat: s.aiChat.withConnection(
            s.aiChat.provider,
            (connection) => connection.copyWith(
              models: models,
              model: connection.model.isEmpty && models.isNotEmpty
                  ? models.first.id
                  : connection.model,
            ),
          ),
        ),
      );
  return models;
}
