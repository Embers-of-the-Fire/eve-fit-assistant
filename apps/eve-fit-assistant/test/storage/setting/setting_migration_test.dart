@TestOn("vm")
library;

import "dart:convert";
import "dart:io";

import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/fs/user_store.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  late Directory tempDir;
  late DocStore store;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync("efa_setting_migration_test_");
    PathProvider.appSupportPath = tempDir.path;
    store = createUserDocStore(UserDataDomain.settings);
    await store.init();
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Future<void> initializeWith(Map<String, dynamic>? json) async {
    if (json != null) {
      await store.write("settings.json", jsonEncode(json));
    }
    await AppSettingService.init();
  }

  test("a fresh install defaults to multipurpose", () async {
    await initializeWith(null);

    expect(AppSettingService.appSetting.welcomeCompleted, isFalse);
    expect(AppSettingService.appSetting.presentation, AppPresentation.multipurpose);
    expect(AppSettingService.appSetting.setupStepAcknowledgements, isEmpty);
  });

  test("an existing install without a presentation choice defaults to legacy", () async {
    await initializeWith({"welcomeCompleted": true});

    expect(AppSettingService.appSetting.presentation, AppPresentation.legacy);

    final persisted = jsonDecode(await store.read("settings.json") ?? "{}") as Map<String, dynamic>;
    expect(persisted["presentation"], "legacy");
  });

  test("an unfinished setup without a presentation choice remains multipurpose", () async {
    await initializeWith({"welcomeCompleted": false});

    expect(AppSettingService.appSetting.presentation, AppPresentation.multipurpose);
  });

  for (final presentation in AppPresentation.values) {
    test("an existing ${presentation.name} choice is preserved", () async {
      await initializeWith({"welcomeCompleted": true, "presentation": presentation.name});

      expect(AppSettingService.appSetting.presentation, presentation);
    });
  }
}
