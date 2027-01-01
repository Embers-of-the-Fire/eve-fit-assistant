import "package:eve_fit_assistant/storage/fs/doc_store.dart";

final class MemoryDocStore implements DocStore {
  final values = <String, String>{};

  @override
  Future<void> init() async {}

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<bool> exists(String key) async => values.containsKey(key);

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<List<String>> keys() async => values.keys.toList();
}
