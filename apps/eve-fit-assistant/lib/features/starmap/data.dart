import "package:efa_universe/efa_universe.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/repo/providers.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:flutter/foundation.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

const _resource = "resource://static/universe.pb2";

final hasStarMapProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(resourceBlobProxyProvider).asData?.value?.entry(_resource) != null,
);

Universe _decode(Uint8List bytes) => Universe.fromBuffer(bytes);

final starAtlasProvider = FutureProvider.autoDispose<StarAtlas?>((ref) async {
  final locale = ref.watch(localeProvider).name;
  final names = ref.watch(localizationDbServiceProvider.future);
  final proxy = await ref.watch(resourceBlobProxyProvider.future);
  final bytes = (await proxy?.read(_resource))?.toNullable();
  if (bytes == null) return null;
  final data = await compute(_decode, bytes);
  if (data.systems.isEmpty) return null;
  final ids = [
    for (final region in data.regions) region.nameId,
    for (final constellation in data.constellations) constellation.nameId,
    for (final star in data.systems) star.nameId,
  ];
  final db = await names;
  final localized = await db?.localizedNames(ids, locale) ?? const <int, String>{};
  final english = locale == "en"
      ? localized
      : await db?.localizedNames(ids, "en") ?? const <int, String>{};
  return StarAtlas(data, localized, english);
});
