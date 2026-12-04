import "dart:async";

import "package:efa_error/efa_error.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/storage/character/errors.dart";
import "package:eve_fit_assistant/storage/character/manager.dart";
import "package:eve_fit_assistant/storage/character/schema.dart";
import "package:eve_fit_assistant/utils/riverpod.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:freezed_annotation/freezed_annotation.dart";
import "package:riverpod_annotation/riverpod_annotation.dart";

part "service.freezed.dart";
part "service.g.dart";

@freezed
abstract class CharacterServiceStatus with _$CharacterServiceStatus {
  const factory CharacterServiceStatus.uninitialized() = _CharacterServiceStatusStatusUninitialized;
  const factory CharacterServiceStatus.error({required String message}) =
      _CharacterServiceStatusStatusError;
  const factory CharacterServiceStatus.syncing() = _CharacterServiceStatusStatusSyncing;
  const factory CharacterServiceStatus.loaded({required DateTime lastSync}) =
      _CharacterServiceStatusStatusLoaded;
}

@freezed
abstract class CharacterServiceState with _$CharacterServiceState {
  const factory CharacterServiceState.notInitialized() = _CharacterServiceStateNotInitialized;
  const factory CharacterServiceState.error({required CharacterServiceStatus status}) =
      _CharacterServiceStateError;
  const factory CharacterServiceState.loaded({
    required CharacterServiceStatus status,
    required CharacterStorage character,
  }) = _CharacterServiceStateLoaded;

  const CharacterServiceState._();

  bool get isInitialized => when(
    notInitialized: () => false,
    error: (status) => false,
    loaded: (status, character) => true,
  );
  CharacterStorage get character => when(
    notInitialized: () {
      final stackTrace = StackTrace.current;
      error("Invalid character service access: character not initialized", stackTrace: stackTrace);
      throw StateError("Character service not initialized");
    },
    error: (status) {
      final message = status.maybeWhen(
        error: (message) => message,
        orElse: () => "Character service error",
      );
      final stackTrace = StackTrace.current;
      error("Invalid character service access: $message", stackTrace: stackTrace);
      throw StateError(message);
    },
    loaded: (status, character) => character,
  );
  CharacterServiceStatus get status => when(
    notInitialized: CharacterServiceStatus.uninitialized,
    error: (status) => status,
    loaded: (status, character) => status,
  );
}

@riverpodSingleton
CharacterStorage character(Ref ref) =>
    ref.watch(characterServiceProvider.select((value) => value.character));

@riverpodSingleton
CharacterServiceStatus characterStatus(Ref ref) =>
    ref.watch(characterServiceProvider.select((value) => value.status));

@riverpodSingleton
class CharacterService extends _$CharacterService {
  /// Registered identity for the latest load/save failure.
  ///
  /// The status message remains available to existing status consumers.
  ErrorInfo? failure;

  @override
  CharacterServiceState build() => const CharacterServiceState.notInitialized();

  /// The id of the currently loaded character, or null if not initialized.
  ///
  /// Exposed because [state] is protected, and widgets need this check in
  /// life-cycle methods (e.g. dispose) where reading providers is unsafe.
  String? get currentCharacterId => state.isInitialized ? state.character.characterId : null;

  Future<void> _loadFromDisk(String characterId) async {
    if (state.isInitialized) {
      warning("Character service already initialized, force loading");
    }
    state = const CharacterServiceState.notInitialized();
    failure = null;
    try {
      final character = await ref
          .read(characterRegistryManagerProvider.notifier)
          .loadCharacter(characterId);
      state = CharacterServiceState.loaded(
        status: CharacterServiceStatus.loaded(lastSync: DateTime.now()),
        character: character,
      );
    } on Object catch (errorValue, stackTrace) {
      error("Failed to load character $characterId", error: errorValue, stackTrace: stackTrace);
      failure = errorValue is ErrorInfo ? errorValue : CharacterErrors.load;
      final message = formatInlineError(failure!);
      state = CharacterServiceState.error(status: CharacterServiceStatus.error(message: message));
    }
  }

  Future<bool> _syncToDisk({bool setState = true}) async {
    if (!state.isInitialized) {
      error("Cannot sync character service: not initialized");
      return false;
    }
    final character = state.character;
    if (CharacterRegistryManager.isBuiltInCharacterId(character.characterId)) {
      return true;
    }
    state = CharacterServiceState.loaded(
      status: const CharacterServiceStatus.syncing(),
      character: character,
    );
    final savedCharacter = await _saveCharacter(character, touch: false);
    if (savedCharacter == null) {
      return false;
    }
    if (setState) {
      state = CharacterServiceState.loaded(
        status: CharacterServiceStatus.loaded(lastSync: DateTime.now()),
        character: savedCharacter,
      );
    }
    return true;
  }

  Future<CharacterStorage?> _saveCharacter(
    CharacterStorage character, {
    required bool touch,
  }) async {
    failure = null;
    try {
      return await ref
          .read(characterRegistryManagerProvider.notifier)
          .saveCharacter(character, touch: touch);
    } on Object catch (errorValue, stackTrace) {
      error(
        "Failed to save character ${character.characterId}",
        error: errorValue,
        stackTrace: stackTrace,
      );
      failure = errorValue is ErrorInfo ? errorValue : CharacterErrors.save;
      final message = formatInlineError(failure!);
      state = CharacterServiceState.loaded(
        status: CharacterServiceStatus.error(message: message),
        character: character,
      );
      return null;
    }
  }

  Future<void> mount(String characterId) async {
    await _loadFromDisk(characterId);
  }

  Future<void> unmount() async {
    if (await _syncToDisk()) {
      state = const CharacterServiceState.notInitialized();
    }
  }

  Future<bool> update(CharacterStorage Function(CharacterStorage) updater) async {
    if (!state.isInitialized) {
      error("Cannot update character service: not initialized");
      return false;
    }
    final character = updater(state.character);
    state = CharacterServiceState.loaded(
      status: const CharacterServiceStatus.syncing(),
      character: character,
    );
    final savedCharacter = await _saveCharacter(character, touch: true);
    if (savedCharacter == null) {
      return false;
    }
    state = CharacterServiceState.loaded(
      status: CharacterServiceStatus.loaded(lastSync: DateTime.now()),
      character: savedCharacter,
    );
    return true;
  }
}
