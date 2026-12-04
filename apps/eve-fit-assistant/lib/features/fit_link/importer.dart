import "package:efa_error/efa_error.dart";
import "package:efa_fit/efa_fit.dart";
import "package:efa_platform_client/efa_platform_client.dart";
import "package:efa_proto/fit_request.pb.dart";
import "package:eve_fit_assistant/config/logger.dart";
import "package:eve_fit_assistant/features/account/providers.dart";
import "package:eve_fit_assistant/features/fit_link/state_import.dart";
import "package:eve_fit_assistant/storage/character/manager.dart";
import "package:eve_fit_assistant/storage/character/schema.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/persistence.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Expected fit-link import failure.
///
/// [info] is the registered presentation payload. [isValidationFailure]
/// distinguishes local link/payload validation failures (a blocking dialog
/// surface) from transport or upstream failures (a transient snackbar
/// surface); it is presentation metadata, not a second identity.
class FitLinkImportException implements Exception {
  const FitLinkImportException(this.info, {this.detail, this.isValidationFailure = false});

  final ErrorInfo info;
  final String? detail;
  final bool isValidationFailure;

  @override
  String toString() => "FitLinkImportException($info, detail: $detail)";
}

class FitLinkImporter {
  const FitLinkImporter(this.ref);

  final Ref ref;

  Future<FitMetadata> import(Uri uri) =>
      _importParsed(uri, parseFitLinkUri(uri), isFitPath: canonicalPathOf(uri) != null);

  Future<FitMetadata> importBootUri(Uri uri) => _importParsed(
    uri,
    parseFitLinkBootUri(uri),
    isFitPath: uri.path == fitLinkCanonicalPath || uri.path == fitLinkRegisteredCanonicalPath,
  );

  /// Imports a registered fit directly by its content-addressed hash — the
  /// in-app counterpart of following an `efa://fit/registered` link, used by
  /// the platform post page's open-in-app action. The hash is validated by
  /// the same link grammar as external links.
  Future<FitMetadata> importRegistered(String fitHash) async {
    if (!fitLinkHashPattern.hasMatch(fitHash)) {
      throw FitLinkImportException(Errors.fitLinkInvalid(), isValidationFailure: true);
    }
    return import(buildFitLinkRegisteredAppUri(fitHash));
  }

  Future<FitMetadata> _importParsed(
    Uri uri,
    FitLinkParseResult? parsed, {
    required bool isFitPath,
  }) async => switch (parsed) {
    FitLinkRaw(:final payload) => _importRaw(payload),
    FitLinkRegistered(:final fitHash) => _importRegistered(fitHash),
    null when isFitPath => throw FitLinkImportException(
      Errors.fitLinkInvalid(),
      isValidationFailure: true,
    ),
    null => throw FitLinkNotFoundException(uri),
  };

  Future<FitMetadata> _importRaw(String payload) async {
    final fit = parsePayload(payload);
    return ref.read(fitManagerProvider.notifier).importFit(fit);
  }

  /// Imports a registered fit link: the URL carries only the fit hash, so the
  /// canonical state is retrieved from the platform API and converted back
  /// into a [FitStorage] (see `fitStateToStorage`).
  Future<FitMetadata> _importRegistered(String fitHash) async {
    final session = await ref.read(platformSessionProvider.future);
    final FitState? state;
    try {
      state = await session.getFitState(fitHash);
    } on PlatformApiException catch (error) {
      // The platform client already decodes the wire envelope into a typed
      // ErrorInfo (1001 for transport failures); preserve it as-is.
      throw FitLinkImportException(error.errorInfo ?? Errors.unexpected());
    }
    if (state == null) {
      throw FitLinkImportException(Errors.fitLinkNotFound());
    }
    final header = (await _tryGetSnapshot(session, fitHash))?.header;
    final characterId = await _resolveCharacterId(state);
    final converted = fitStateToStorage(state, characterId: characterId);
    final metadata = FitMetadata(
      // Placeholders; FitManager.importFit assigns the id, stamps the active
      // checkout, and refreshes the timestamps.
      fitId: "",
      shipTypeId: state.shipTypeId,
      name: header?.fitName ?? "",
      lastModified: DateTime.now().millisecondsSinceEpoch,
      description: header?.description ?? "",
      checkoutRef: const CheckoutRef(checkoutId: "", serverId: ""),
    );
    return ref
        .read(fitManagerProvider.notifier)
        .importFit(
          FitStorage(
            metadata: metadata,
            body: converted.body,
            dynamicRegistry: converted.dynamicRegistry,
          ),
        );
  }

  /// The snapshot carries the display metadata (name, description) the state
  /// lacks; the import still proceeds when it cannot be retrieved.
  Future<FitSnapshot?> _tryGetSnapshot(PlatformSession session, String fitHash) async {
    try {
      return await session.getFitSnapshot(fitHash);
    } on Object catch (e) {
      warning("Registered fit import: snapshot metadata unavailable for $fitHash: $e");
      return null;
    }
  }

  /// Registered fits carry an explicit skill map instead of a local character
  /// reference. Built-in profiles map back to their predefined ids (by the
  /// display-name convention of `FitUploadRequestBuilder`); a character id
  /// that already exists locally is reused; anything else is recreated as a
  /// new custom character from the uploaded skills.
  Future<String> _resolveCharacterId(FitState state) async {
    final character = state.hasCharacter() ? state.character : null;
    final characterId = character != null && character.hasCharacterId()
        ? character.characterId
        : "";
    if (CharacterRegistryManager.isBuiltInCharacterId(characterId)) return characterId;
    if (characterId.isNotEmpty &&
        ref.read(characterRegistryManagerProvider).characters.containsKey(characterId)) {
      return characterId;
    }
    if (characterId.isEmpty) {
      final builtin = switch (character?.names["en"]) {
        "All 5" => predefinedMaxCharacterId,
        "All 0" => predefinedZeroCharacterId,
        "Alpha Max" => predefinedAlphaMaxCharacterId,
        _ => null,
      };
      if (builtin != null) return builtin;
    }
    final name = character?.names["en"];
    final created = await ref
        .read(characterRegistryManagerProvider.notifier)
        .importCharacter(
          name: name == null || name.trim().isEmpty ? "Imported Character" : name.trim(),
          skills: {for (final skill in state.skills) skill.typeId: skill.level},
        );
    info("Registered fit import: created character ${created.characterId} (${created.name})");
    return created.characterId;
  }

  /// Decodes a raw link payload into a [FitStorage].
  ///
  /// The shared `efa_fit` codec and the app persistence layer stay
  /// UI-independent; their exceptions map to registry IDs here at the
  /// consumer boundary. The real exception is logged, never surfaced.
  FitStorage parsePayload(String payload) {
    try {
      final decoded = decodeEfaFitLinkPayload(payload);
      return decodeNativeFitPayload(decoded).fit;
    } on EfaFitFormatException catch (e) {
      warning("Fit link rejected: ${e.code} ${_summarizePayload(payload)}");
      throw FitLinkImportException(
        e.code == EfaFitFormatErrorCode.unsupportedVersion
            ? Errors.fitLinkVersionUnsupported()
            : Errors.fitLinkPayloadInvalid(),
        detail: e.code.name,
        isValidationFailure: true,
      );
    } on FitPersistenceException catch (e) {
      warning("Fit link rejected: ${e.code} ${_summarizePayload(payload)}");
      throw FitLinkImportException(
        e.code == FitPersistenceErrorCode.unsupportedVersion
            ? Errors.fitLinkVersionUnsupported(version: e.version)
            : Errors.fitLinkPayloadInvalid(),
        detail: e.code.name,
        isValidationFailure: true,
      );
    } on Object catch (e) {
      warning("Fit link rejected: unexpected decode failure $e ${_summarizePayload(payload)}");
      throw FitLinkImportException(Errors.fitLinkPayloadInvalid(), isValidationFailure: true);
    }
  }

  static String _summarizePayload(String payload) {
    const headLength = 32;
    final head = payload.length <= headLength ? payload : payload.substring(0, headLength);
    return "(length: ${payload.length}, head: $head)";
  }
}
