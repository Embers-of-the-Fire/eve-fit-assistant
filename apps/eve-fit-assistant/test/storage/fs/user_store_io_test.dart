@TestOn("vm")
library;

import "dart:io";

import "package:eve_fit_assistant/config/paths.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/fs/file_doc_store.dart";
import "package:eve_fit_assistant/storage/fs/user_store.dart";
import "package:flutter_test/flutter_test.dart";
import "package:path/path.dart" as p;

void main() {
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync("efa_workspace_store_");
    PathProvider.appSupportPath = temp.path;
  });

  tearDown(() => temp.deleteSync(recursive: true));

  test("workspace uses its runtime document store", () async {
    final store = createUserDocStore(UserDataDomain.workspace);
    expect(store, isA<FileDocStore>());
    expect((store as FileDocStore).rootPath, PathProvider.workspacePath);

    await store.init();
    await store.write("workspace.json", '{"version":1,"activities":[]}');
    final file = File(p.join(PathProvider.workspacePath, "workspace.json"));
    expect(file.existsSync(), isTrue);
    expect(await store.read("workspace.json"), '{"version":1,"activities":[]}');
  });
}
