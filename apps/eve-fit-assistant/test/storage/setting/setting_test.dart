import "dart:convert";

import "package:eve_fit_assistant/config/locale.dart";
import "package:eve_fit_assistant/config/type_list.dart";
import "package:eve_fit_assistant/config/workspace_layout.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter_test/flutter_test.dart";
import "package:riverpod/riverpod.dart";

void main() {
  AppSetting testAppSetting(Locale locale) => AppSetting(
    locale: locale,
    enableDebugLog: false,
    shipSelectListDisplayVariant: TypeListDisplayVariant.marketGroup,
    showCheckoutImpactWarnings: true,
    typeListReturnBehavior: TypeListReturnBehavior.previousPage,
    developerMode: false,
  );

  test("localeProvider returns locale from overridden AppSettingService", () {
    final container = ProviderContainer(
      overrides: [appSettingServiceProvider.overrideWithValue(testAppSetting(Locale.zh))],
    );
    addTearDown(container.dispose);

    expect(container.read(localeProvider), Locale.zh);
  });

  test("fontScaleProvider returns default font scale from overridden AppSettingService", () {
    final container = ProviderContainer(
      overrides: [appSettingServiceProvider.overrideWithValue(testAppSetting(Locale.en))],
    );
    addTearDown(container.dispose);

    expect(container.read(fontScaleProvider), 1.0);
  });

  test("workspace layout settings default to automatic for legacy JSON", () {
    final json =
        (jsonDecode(jsonEncode(testAppSetting(Locale.en).toJson())) as Map<String, dynamic>)
          ..remove("workspaceTileStyle")
          ..remove("workspaceColumnMode");

    final setting = AppSetting.fromJson(json);

    expect(setting.workspaceTileStyle, WorkspaceTileStyle.automatic);
    expect(setting.workspaceColumnMode, WorkspaceColumnMode.automatic);
  });

  test("presentation defaults to multipurpose when JSON omits it", () {
    final json =
        (jsonDecode(jsonEncode(testAppSetting(Locale.en).toJson())) as Map<String, dynamic>)
          ..remove("presentation");

    expect(AppSetting.fromJson(json).presentation, AppPresentation.multipurpose);
  });

  test("presentation choice roundtrips and unknown values use multipurpose", () {
    final original = testAppSetting(Locale.en).copyWith(presentation: AppPresentation.legacy);
    final roundtripped = AppSetting.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );
    final unknownJson =
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>
          ..["presentation"] = "future";
    final unknown = AppSetting.fromJson(unknownJson);

    expect(roundtripped.presentation, AppPresentation.legacy);
    expect(unknown.presentation, AppPresentation.multipurpose);
  });

  test("setup step acknowledgements default and roundtrip", () {
    final missingJson =
        (jsonDecode(jsonEncode(testAppSetting(Locale.en).toJson())) as Map<String, dynamic>)
          ..remove("setupStepAcknowledgements");
    final original = testAppSetting(
      Locale.en,
    ).copyWith(setupStepAcknowledgements: {"presentation": 1, "future-feature": 3});

    expect(AppSetting.fromJson(missingJson).setupStepAcknowledgements, isEmpty);
    expect(
      AppSetting.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      ).setupStepAcknowledgements,
      original.setupStepAcknowledgements,
    );
  });

  test("workspace layout settings roundtrip", () {
    final original = testAppSetting(Locale.en).copyWith(
      workspaceTileStyle: WorkspaceTileStyle.compact,
      workspaceColumnMode: WorkspaceColumnMode.forceTwoColumns,
    );

    final setting = AppSetting.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );

    expect(setting.workspaceTileStyle, WorkspaceTileStyle.compact);
    expect(setting.workspaceColumnMode, WorkspaceColumnMode.forceTwoColumns);
  });

  test("unknown workspace layout settings fall back to automatic", () {
    final json =
        (jsonDecode(jsonEncode(testAppSetting(Locale.en).toJson())) as Map<String, dynamic>)
          ..["workspaceTileStyle"] = "future-style"
          ..["workspaceColumnMode"] = "future-column-mode";

    final setting = AppSetting.fromJson(json);

    expect(setting.workspaceTileStyle, WorkspaceTileStyle.automatic);
    expect(setting.workspaceColumnMode, WorkspaceColumnMode.automatic);
  });

  test("localeProvider falls back to en when appSetting is set to en", () {
    final container = ProviderContainer(
      overrides: [appSettingServiceProvider.overrideWithValue(testAppSetting(Locale.en))],
    );
    addTearDown(container.dispose);

    expect(container.read(localeProvider), Locale.en);
  });

  test("AiChatSetting parses legacy string model list", () {
    final setting = AiChatSetting.fromJson(
      jsonDecode(
            '{"baseUrl":"https://api.deepseek.com","model":"deepseek-v4-flash",'
            '"models":["deepseek-v4-flash","deepseek-v4-pro"]}',
          )
          as Map<String, dynamic>,
    );

    expect(setting.provider, ChatProvider.openAiCompatible);
    expect(setting.baseUrl, "https://api.deepseek.com");
    expect(setting.model, "deepseek-v4-flash");
    expect(setting.models, hasLength(2));
    expect(setting.models.first.id, "deepseek-v4-flash");
    expect(setting.models.first.ownedBy, isNull);
  });

  test("AiChatSetting roundtrips models with ownedBy", () {
    const setting = AiChatSetting(
      connections: {
        ChatProvider.deepSeek: AiChatConnection(
          models: [
            AiChatModel(id: "deepseek-v4-pro", ownedBy: "deepseek"),
            AiChatModel(id: "local-model"),
          ],
        ),
      },
    );

    final decoded = AiChatSetting.fromJson(
      jsonDecode(jsonEncode(setting.toJson())) as Map<String, dynamic>,
    );

    expect(decoded, setting);
    expect(decoded.connections[ChatProvider.deepSeek]!.models.first.ownedBy, "deepseek");
  });

  test("AiChatSetting resolves provider defaults for blank connection", () {
    const setting = AiChatSetting(provider: ChatProvider.anthropic);

    expect(setting.baseUrl, ChatProvider.anthropic.defaultBaseUrl);
    expect(setting.model, ChatProvider.anthropic.defaultModel);
    expect(setting.models, isEmpty);
  });

  test("AiChatSetting withConnection keeps other providers untouched", () {
    const initial = AiChatSetting(
      provider: ChatProvider.deepSeek,
      connections: {
        ChatProvider.openAiCompatible: AiChatConnection(baseUrl: "http://localhost:11434/v1"),
      },
    );

    final updated = initial.withConnection(
      ChatProvider.deepSeek,
      (connection) => connection.copyWith(model: "deepseek-chat"),
    );

    expect(updated.model, "deepseek-chat");
    expect(
      updated.connections[ChatProvider.openAiCompatible]!.baseUrl,
      "http://localhost:11434/v1",
    );
  });

  test("AiChatSetting skips unknown provider keys in connections", () {
    final setting = AiChatSetting.fromJson(
      jsonDecode(
            '{"provider":"anthropic","connections":{"anthropic":{"model":"claude"},'
            '"unknownProvider":{"model":"x"}}}',
          )
          as Map<String, dynamic>,
    );

    expect(setting.provider, ChatProvider.anthropic);
    expect(setting.connections.keys, [ChatProvider.anthropic]);
    expect(setting.model, "claude");
  });

  test("RemoteContentSetting defaults to the stable channel and weekly cadence", () {
    final setting = RemoteContentSetting.fromJson(const {});

    expect(setting.channel, "stable");
    expect(setting.cadence, "weekly");
  });

  test("RemoteContentSetting reads legacy JSON without cadence", () {
    final setting = RemoteContentSetting.fromJson(const {"channel": "testing"});

    expect(setting.channel, "testing");
    expect(setting.cadence, "weekly");
  });

  test("channel and cadence writes do not clobber each other", () {
    const setting = RemoteContentSetting();

    final byChannel = setting.copyWith(channel: "testing");
    expect(byChannel.channel, "testing");
    expect(byChannel.cadence, "weekly");

    final byCadence = setting.copyWith(cadence: "monthly");
    expect(byCadence.channel, "stable");
    expect(byCadence.cadence, "monthly");
  });
}
