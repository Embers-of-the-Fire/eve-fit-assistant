@TestOn("vm")
library;

import "dart:io";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/components/error/app_error_view.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/pages/character/page.dart";
import "package:eve_fit_assistant/storage/character/errors.dart";
import "package:eve_fit_assistant/storage/character/manager.dart";
import "package:eve_fit_assistant/storage/character/schema.dart";
import "package:eve_fit_assistant/storage/character/service.dart";
import "package:eve_fit_assistant/storage/fs/doc_store.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_test/flutter_test.dart";
import "package:fpdart/fpdart.dart";

import "../../test_helpers.dart";

const _character = CharacterStorage(
  characterId: "custom",
  name: "Character",
  description: "",
  lastModified: 0,
  checkoutRef: CheckoutRef(checkoutId: "", serverId: ""),
  skills: {123: 3},
);

class _Registry extends CharacterRegistryManager {
  Object? loadFailure;
  Object? saveFailure;

  @override
  CharacterRegistry build() => const CharacterRegistry(characters: IMap.empty());

  @override
  Future<CharacterStorage> loadCharacter(String characterId) async {
    final failure = loadFailure;
    if (failure != null) throw failure;
    return _character;
  }

  @override
  Future<CharacterStorage> saveCharacter(CharacterStorage character, {bool touch = true}) async {
    final failure = saveFailure;
    if (failure != null) throw failure;
    return character;
  }
}

class _Store implements DocStore {
  final documents = <String, String>{"registry.json": "{}"};
  bool failWrites = false;
  bool failDeletes = false;

  @override
  Future<void> init() async {}

  @override
  Future<String?> read(String key) async => documents[key];

  @override
  Future<bool> exists(String key) async => documents.containsKey(key);

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw const FileSystemException("private storage path");
    documents[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failDeletes) throw const FileSystemException("private storage path");
    documents.remove(key);
  }

  @override
  Future<List<String>> keys() async => documents.keys.toList();
}

void main() {
  setUpAll(() {
    GlobalLogger.init(
      Directory.systemTemp.createTempSync("efa_character_errors_").path,
      enableDebugLog: false,
    );
  });

  for (final error in [
    Errors.characterLoadFailed(),
    Errors.characterSaveFailed(),
    Errors.characterCreateFailed(),
    Errors.characterCloneFailed(),
    Errors.characterDeleteFailed(),
  ]) {
    test("character boundary registers ${error.id} and retains successful values", () async {
      expect(await characterOperation(error, () async => 42), 42);
      await expectLater(
        characterOperation<int>(error, () async => throw StateError("private path")),
        throwsA(same(error)),
      );
    });
  }

  test("character boundary retains unknown numeric identity", () async {
    const unknown = ErrorInfo(id: 4294967295, tag: "future.character");
    await expectLater(
      characterOperation<int>(Errors.characterCreateFailed(), () async => throw unknown),
      throwsA(same(unknown)),
    );
  });

  test("service load failure is registered and clears after a successful retry", () async {
    final registry = _Registry()..loadFailure = StateError("private path");
    final container = ProviderContainer(
      overrides: [characterRegistryManagerProvider.overrideWith(() => registry)],
    );
    addTearDown(container.dispose);
    final service = container.read(characterServiceProvider.notifier);

    await service.mount("custom");
    expect(service.failure?.id, ErrorIds.characterLoadFailed);
    expect(container.read(characterServiceProvider).isInitialized, isFalse);
    final statusMessage = container
        .read(characterServiceProvider)
        .status
        .maybeWhen(error: (message) => message, orElse: () => "");
    expect(statusMessage, startsWith("[E24021] "));
    expect(statusMessage, isNot(contains("private path")));

    registry.loadFailure = null;
    await service.mount("custom");
    expect(service.failure, isNull);
    expect(container.read(characterServiceProvider).character, _character);
  });

  test("failed save keeps edits and the registered cause until retry succeeds", () async {
    final registry = _Registry()..saveFailure = StateError("private storage exception");
    final container = ProviderContainer(
      overrides: [characterRegistryManagerProvider.overrideWith(() => registry)],
    );
    addTearDown(container.dispose);
    final service = container.read(characterServiceProvider.notifier);
    await service.mount("custom");

    expect(await service.update((character) => character.copyWith(name: "Edited")), isFalse);
    expect(service.failure?.id, ErrorIds.characterSaveFailed);
    expect(container.read(characterServiceProvider).character.name, "Edited");

    registry.saveFailure = null;
    expect(await service.update((character) => character), isTrue);
    expect(service.failure, isNull);
    expect(container.read(characterServiceProvider).character.name, "Edited");
  });

  test("service preserves unknown identities from storage", () async {
    const unknown = ErrorInfo(id: 4294967295, tag: "future.character");
    final registry = _Registry()..loadFailure = unknown;
    final container = ProviderContainer(
      overrides: [characterRegistryManagerProvider.overrideWith(() => registry)],
    );
    addTearDown(container.dispose);
    final service = container.read(characterServiceProvider.notifier);
    await service.mount("custom");
    expect(service.failure, same(unknown));
  });

  test("manager registers missing/corrupt profiles and each persistence origin", () async {
    final store = _Store();
    final container = ProviderContainer(
      overrides: [
        charactersDocStoreProvider.overrideWithValue(store),
        activeCheckoutProvider.overrideWithValue(const None()),
        activeCheckoutIdProvider.overrideWithValue(const None()),
      ],
    );
    addTearDown(container.dispose);
    final manager = container.read(characterRegistryManagerProvider.notifier);
    // Let the registry's initial asynchronous read finish before exercising writes.
    await Future<void>.delayed(Duration.zero);

    await expectLater(
      manager.loadCharacter("missing"),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterLoadFailed)),
    );
    store.documents["corrupt.json"] = "{";
    await expectLater(
      manager.loadCharacter("corrupt"),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterLoadFailed)),
    );
    expect(await manager.tryLoadCharacter("missing"), isNull);

    store.failWrites = true;
    await expectLater(
      manager.saveCharacter(_character),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterSaveFailed)),
    );
    await expectLater(
      manager.createCharacter(name: "New"),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterCreateFailed)),
    );
    await expectLater(
      manager.cloneCharacter(predefinedMaxCharacterId),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterCloneFailed)),
    );
    await expectLater(
      manager.importCharacter(name: "Imported", skills: const {123: 4}),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterCreateFailed)),
    );
    store.failWrites = false;
    store.failDeletes = true;
    await expectLater(
      manager.deleteCharacter("custom"),
      throwsA(isA<ErrorInfo>().having((error) => error.id, "id", ErrorIds.characterDeleteFailed)),
    );
  });

  testWidgets("character load panel keeps unknown identity and hides raw attributes", (
    tester,
  ) async {
    const unknown = ErrorInfo(
      id: 4294967295,
      tag: "future.character",
      attributes: {"private": "private storage path"},
    );
    final registry = _Registry()..loadFailure = unknown;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [characterRegistryManagerProvider.overrideWith(() => registry)],
        child: testApp(const CharacterEditPage(characterId: "custom")),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.textContaining("private storage path"), findsNothing);
    await tester.tap(find.text("错误详情"));
    await tester.pumpAndSettle();
    expect(find.textContaining("ErrorID 4294967295"), findsOneWidget);
    expect(find.textContaining("future.character"), findsOneWidget);
    expect(find.textContaining("private storage path"), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
