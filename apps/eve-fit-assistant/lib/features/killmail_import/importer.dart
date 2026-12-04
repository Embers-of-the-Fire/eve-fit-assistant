import "package:efa_error/efa_error.dart";
import "package:efa_fit/efa_fit.dart";
import "package:efa_proto/fit.pb.dart";
import "package:eve_fit_assistant/features/killmail_import/killboard_client.dart";
import "package:eve_fit_assistant/features/killmail_import/killboard_server.dart";
import "package:eve_fit_assistant/storage/fit/manager.dart";
import "package:eve_fit_assistant/storage/fit/schema.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/models/checkout_ref.dart";
import "package:eve_fit_assistant/utils/native_convert.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:fpdart/fpdart.dart";

enum KillmailImportErrorCode {
  emptyInput,
  invalidUrl,
  notFound,
  fetchBlocked,
  fetchFailed,
  invalidKillmail,
  unavailableShip,
  unavailableData,
}

/// Expected killmail import failure.
///
/// [code] stays the control-flow identity for callers and tests; [info] is
/// the registered presentation payload and is always present, so UI surfaces
/// never fall back to unregistered copy for expected failures.
class KillmailImportException implements Exception {
  const KillmailImportException(this.code, {required this.info, this.detail});

  final KillmailImportErrorCode code;
  final ErrorInfo info;
  final String? detail;

  @override
  String toString() => "KillmailImportException($code, detail: $detail)";
}

class KillmailImporter {
  const KillmailImporter(this.ref);

  final WidgetRef ref;

  /// Imports the killmail behind a killboard URL or bare killmail ID. Bare
  /// IDs require [server]; URLs carry their server in the host.
  Future<FitMetadata> importFromUrl(String input, {KillboardServer? server}) async {
    final text = input.trim();
    if (text.isEmpty) {
      throw KillmailImportException(
        KillmailImportErrorCode.emptyInput,
        info: Errors.fitImportKillmailEmptyInput(),
      );
    }

    final fromUrl = KillboardClient.parseKillUrl(text);
    final (resolvedServer, killmailId) = switch ((fromUrl, server, int.tryParse(text))) {
      (final parsed?, _, _) => parsed,
      (null, final selected?, final bareId?) => (selected, bareId),
      _ => throw KillmailImportException(
        KillmailImportErrorCode.invalidUrl,
        info: Errors.fitImportKillmailInvalidUrl(),
      ),
    };

    final client = KillboardClient();
    final Killmail killmail;
    try {
      killmail = await client.fetchKillmail(resolvedServer, killmailId);
    } on KillboardFetchException catch (error) {
      throw switch (error.code) {
        KillboardFetchErrorCode.notFound => KillmailImportException(
          KillmailImportErrorCode.notFound,
          detail: error.detail,
          info: Errors.fitImportKillmailNotFound(
            killmailId: int.tryParse(error.detail ?? "") ?? killmailId,
          ),
        ),
        KillboardFetchErrorCode.blocked => KillmailImportException(
          KillmailImportErrorCode.fetchBlocked,
          info: Errors.fitImportKillmailFetchBlocked(),
        ),
        KillboardFetchErrorCode.fetchFailed => KillmailImportException(
          KillmailImportErrorCode.fetchFailed,
          detail: error.detail,
          info: Errors.fitImportKillmailFetchFailed(),
        ),
        KillboardFetchErrorCode.networkUnavailable => KillmailImportException(
          KillmailImportErrorCode.fetchFailed,
          info: Errors.networkUnavailable(),
        ),
        KillboardFetchErrorCode.invalidResponse => KillmailImportException(
          KillmailImportErrorCode.invalidKillmail,
          info: Errors.fitImportKillmailUpstreamInvalid(),
        ),
      };
    } finally {
      client.dispose();
    }

    return _import(killmailToFit(killmail), sourceUri: resolvedServer.killmailPageUri(killmailId));
  }

  /// Imports a killmail from pasted ESI/zKillboard JSON (fallback for when
  /// the killboard API cannot be reached, e.g. behind a WAF challenge).
  Future<FitMetadata> importFromJson(String input) async {
    final text = input.trim();
    if (text.isEmpty) {
      throw KillmailImportException(
        KillmailImportErrorCode.emptyInput,
        info: Errors.fitImportKillmailEmptyInput(),
      );
    }
    final Killmail killmail;
    try {
      killmail = parseKillmailJson(text);
    } on KillmailFormatException {
      // User-pasted JSON is a user-boundary failure, distinct from the
      // upstream boundary (12016) even though both mean "malformed killmail".
      throw KillmailImportException(
        KillmailImportErrorCode.invalidKillmail,
        info: Errors.fitImportKillmailInvalidJson(),
      );
    }
    return _import(killmailToFit(killmail));
  }

  Future<FitMetadata> _import(KillmailFit parsed, {Uri? sourceUri}) async {
    final collection = ref.read(repoCollectionProvider);
    if (collection == null) {
      throw KillmailImportException(
        KillmailImportErrorCode.unavailableData,
        info: Errors.fitImportKillmailDataUnavailable(),
      );
    }
    final ship = collection.getShip(parsed.shipTypeId);
    if (ship == null) {
      throw KillmailImportException(
        KillmailImportErrorCode.unavailableShip,
        detail: "${parsed.shipTypeId}",
        info: Errors.fitImportKillmailShipUnavailable(shipTypeId: parsed.shipTypeId),
      );
    }

    var fit = FitStorage.empty(
      FitMetadata(
        fitId: "import-preview",
        shipTypeId: parsed.shipTypeId,
        name: "KM ${parsed.killmailId}",
        lastModified: 0,
        description: sourceUri?.toString() ?? "",
        checkoutRef: const CheckoutRef(checkoutId: "", serverId: ""),
      ),
      ship,
    );

    for (final rack in KillmailRack.values) {
      final slots = parsed.racks[rack];
      if (slots == null) continue;
      for (final entry in slots.entries) {
        // ESI lists loaded charges as ordinary items under the module's flag,
        // so a slot may carry several candidates. The static slot data decides
        // which one is the module (quantity/singleton are unreliable: slot
        // entries can arrive with singleton 0 and quantity 1); the rest are
        // ignored as charges.
        final typeId = _resolveModuleType(collection.slots, rack, entry.value);
        fit = _setModuleAt(
          fit,
          rack,
          entry.key,
          FitModuleItem(
            itemId: FitStorageItemId.item(id: typeId),
            // Killmails do not record module state; default like the app's
            // own equip paths: activatable modules come in active,
            // passive-only ones online.
            state: _defaultModuleState(collection.slots, rack, typeId),
            charge: const Option.none(),
          ),
        );
      }
    }

    fit = fit.copyWith(
      body: fit.body.copyWith(
        drones: [
          for (final drone in parsed.drones)
            FitDroneItem(
              itemId: FitStorageItemId.item(id: drone.typeId),
              state: FitItemState.passive,
              quantity: drone.quantity,
            ),
        ].toIList(),
        fighters: [
          for (final (groupIndex, fighter) in parsed.fighters.indexed)
            FitFighterItem(
              itemId: FitStorageItemId.item(id: fighter.typeId),
              groupId: groupIndex,
              quantity: fighter.quantity,
              fighterAbility: 0,
            ),
        ].toIList(),
      ),
    );

    return ref.read(fitManagerProvider.notifier).importFit(fit);
  }

  bool _isSlotType(Slots slotsInfo, KillmailRack rack, int typeId) => switch (rack) {
    KillmailRack.high => slotsInfo.highSlots.containsKey(typeId),
    KillmailRack.medium => slotsInfo.mediumSlots.containsKey(typeId),
    KillmailRack.low => slotsInfo.lowSlots.containsKey(typeId),
    KillmailRack.rig => slotsInfo.rigSlots.containsKey(typeId),
    KillmailRack.subsystem => slotsInfo.subsystemSlots.containsKey(typeId),
    KillmailRack.service => slotsInfo.serviceSlots.containsKey(typeId),
  };

  /// Picks the module among same-flag candidates: the first candidate the
  /// static data recognizes as a module for [rack], falling back to the first
  /// candidate when none is recognized.
  int _resolveModuleType(Slots slotsInfo, KillmailRack rack, List<int> candidates) {
    for (final typeId in candidates) {
      if (_isSlotType(slotsInfo, rack, typeId)) return typeId;
    }
    return candidates.first;
  }

  FitItemState _defaultModuleState(Slots slotsInfo, KillmailRack rack, int typeId) {
    final maxState = switch (rack) {
      KillmailRack.high => slotsInfo.highSlots[typeId]?.maxState,
      KillmailRack.medium => slotsInfo.mediumSlots[typeId]?.maxState,
      KillmailRack.low => slotsInfo.lowSlots[typeId]?.maxState,
      KillmailRack.rig => slotsInfo.rigSlots[typeId]?.maxState,
      KillmailRack.subsystem => slotsInfo.subsystemSlots[typeId]?.maxState,
      KillmailRack.service => slotsInfo.serviceSlots[typeId]?.maxState,
    };
    return (maxState?.dartImpl ?? FitItemState.online).limitToActive;
  }

  FitStorage _setModuleAt(FitStorage fit, KillmailRack rack, int index, FitModuleItem module) {
    // Flags beyond the ship's slot count (e.g. out-of-range ESI flags) are
    // dropped instead of failing the whole import.
    IList<Option<FitModuleItem>> updateList(IList<Option<FitModuleItem>> slots) {
      if (index < 0 || index >= slots.length) return slots;
      return slots.replace(index, some(module));
    }

    return switch (rack) {
      KillmailRack.low => fit.copyWith(
        body: fit.body.copyWith(
          slots: fit.body.slots.copyWith(low: updateList(fit.body.slots.low)),
        ),
      ),
      KillmailRack.medium => fit.copyWith(
        body: fit.body.copyWith(
          slots: fit.body.slots.copyWith(medium: updateList(fit.body.slots.medium)),
        ),
      ),
      KillmailRack.high => fit.copyWith(
        body: fit.body.copyWith(
          slots: fit.body.slots.copyWith(high: updateList(fit.body.slots.high)),
        ),
      ),
      KillmailRack.rig => fit.copyWith(
        body: fit.body.copyWith(
          slots: fit.body.slots.copyWith(rig: updateList(fit.body.slots.rig)),
        ),
      ),
      KillmailRack.subsystem => fit.copyWith(
        body: fit.body.copyWith(
          slots: fit.body.slots.copyWith(subsystem: updateList(fit.body.slots.subsystem)),
        ),
      ),
      KillmailRack.service => fit.copyWith(
        body: fit.body.copyWith(
          slots: fit.body.slots.copyWith(service: updateList(fit.body.slots.service)),
        ),
      ),
    };
  }
}
