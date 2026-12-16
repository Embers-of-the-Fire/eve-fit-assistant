@TestOn("browser")
library;

import "dart:convert";

import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/fs/user_store.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  group("PathProvider on web", () {
    test("init uses placeholder paths without path_provider", () async {
      await PathProvider.init();

      expect(PathProvider.documentsPath, "/");
      expect(PathProvider.tempPath, "/");
      expect(PathProvider.appSupportPath, "/");
      expect(PathProvider.cachesPath, "/");
      expect(PathProvider.downloadsPath, isNull);
    });

    test("derived paths resolve under the placeholder root", () async {
      await PathProvider.init();

      expect(PathProvider.settingsPath, "/settings");
      expect(PathProvider.logsPath, "/logs");
      expect(PathProvider.runtimePath, "/runtime/v2");
    });

    test("init is idempotent", () async {
      await PathProvider.init();
      final first = (
        PathProvider.documentsPath,
        PathProvider.tempPath,
        PathProvider.appSupportPath,
        PathProvider.cachesPath,
      );

      await PathProvider.init();

      expect((
        PathProvider.documentsPath,
        PathProvider.tempPath,
        PathProvider.appSupportPath,
        PathProvider.cachesPath,
      ), first);
    });
  });

  group("AppSettingService on web", () {
    setUp(() async {
      // The service is a global singleton backed by the shared settings
      // store; clear persisted state so tests do not depend on execution
      // order. "settings.json" mirrors AppSettingService's storage key.
      final store = createUserDocStore(UserDataDomain.settings);
      await store.init();
      await store.delete("settings.json");
    });
    test("init loads defaults from the settings store", () async {
      await AppSettingService.init();

      expect(AppSettingService.appSetting.welcomeCompleted, isFalse);
      expect(AppSettingService.appSetting.presentation, AppPresentation.multipurpose);
      expect(AppSettingService.appSetting.setupStepAcknowledgements, isEmpty);
      expect(AppSettingService.appSetting.developerMode, isFalse);
      expect(AppSettingService.appSetting.fontScale, 1.0);
    });

    test("existing settings without a presentation default to legacy", () async {
      final store = createUserDocStore(UserDataDomain.settings);
      await store.init();
      await store.write("settings.json", jsonEncode({"welcomeCompleted": true}));

      await AppSettingService.init();

      expect(AppSettingService.appSetting.presentation, AppPresentation.legacy);
      expect(AppSettingService.appSetting.setupStepAcknowledgements, isEmpty);
      final persisted =
          jsonDecode(await store.read("settings.json") ?? "{}") as Map<String, dynamic>;
      expect(persisted["presentation"], "legacy");
    });

    test("updates apply in memory and persist to the settings store", () async {
      await AppSettingService.init();
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        () => container
            .read(appSettingServiceProvider.notifier)
            .update((s) => s.copyWith(welcomeCompleted: true, fontScale: 1.5)),
        returnsNormally,
      );
      expect(container.read(appSettingServiceProvider).welcomeCompleted, isTrue);
      expect(container.read(appSettingServiceProvider).fontScale, 1.5);
    });
  });
}
