import "dart:math" as math;

import "package:efa_proto/universe.pb.dart";

export "package:efa_proto/universe.pb.dart";

enum MapLevel { region, constellation, system }

/// Straight-line distance in EVE light-years, independent of map projection.
double distanceLightYears(StarSystem from, StarSystem to) {
  const metersPerLightYear = 9.46e15;
  final dx = to.x - from.x;
  final dy = to.y - from.y;
  final dz = to.z - from.z;
  return math.sqrt(dx * dx + dy * dy + dz * dz) / metersPerLightYear;
}

/// Family IDs follow the universe region ranges. Individual special regions
/// use their own ID so new families do not silently join known space.
abstract final class MapSpace {
  static const int known = 10;
  static const int wormhole = 11;
  static const int abyss = 12;
  static const int voidSpace = 14;
  static const int pochven = 10000070;
  static const int exordium = 10001004;

  static int primary(int region) {
    if (region == exordium) return region;
    final family = region ~/ 1000000;
    return switch (family) {
      known || wormhole || abyss || voidSpace => family,
      _ => region,
    };
  }
}

class StarAtlas {
  StarAtlas(Universe data, Map<int, String> localized, Map<int, String> english) {
    void register(int id, int message) {
      names[id] = localized[message] ?? english[message] ?? "$id";
      _english[id] = english[message]?.toLowerCase() ?? "";
      aliases[id] = "${names[id]} ${english[message] ?? ""} $id".toLowerCase();
    }

    for (final area in [...data.regions, ...data.constellations]) {
      register(area.id, area.nameId);
    }
    for (final star in data.systems) {
      register(star.id, star.nameId);
      systems[star.id] = star;
      (regions[star.regionId] ??= []).add(star);
      (constellations[star.constellationId] ??= []).add(star);
      (spaces[MapSpace.primary(star.regionId)] ??= []).add(star);
      if (star.regionId == MapSpace.pochven) {
        (spaces[MapSpace.pochven] ??= []).add(star);
      }
    }
  }

  final Map<int, String> names = {};
  final Map<int, String> _english = {};
  final Map<int, String> aliases = {};
  final Map<int, StarSystem> systems = {};
  final Map<int, List<StarSystem>> regions = {};
  final Map<int, List<StarSystem>> constellations = {};
  final Map<int, List<StarSystem>> spaces = {};

  List<StarSystem> members(int id) => regions[id] ?? constellations[id] ?? [systems[id]!];

  /// Minimum directed gate hops, or null if there is no route.
  int? gateJumps(int from, int to) {
    if (!systems.containsKey(from) || !systems.containsKey(to)) return null;
    final seen = {from};
    var frontier = [from];
    for (var hops = 0; frontier.isNotEmpty; hops++) {
      final next = <int>[];
      for (final id in frontier) {
        if (id == to) return hops;
        for (final gate in systems[id]!.gates) {
          if (seen.add(gate.destination)) next.add(gate.destination);
        }
      }
      frontier = next;
    }
    return null;
  }

  List<int> search(String text) {
    final query = text.trim().toLowerCase();
    if (query.isEmpty) return [];
    final matches = <int>[];
    final prefix = <int>[];
    for (final entry in aliases.entries) {
      if (!entry.value.contains(query)) continue;
      final id = entry.key;
      if (!systems.containsKey(id) && !regions.containsKey(id) && !constellations.containsKey(id)) {
        continue;
      }
      if (names[id]!.toLowerCase() == query || _english[id] == query || "$id" == query) {
        prefix.insert(0, id);
      } else if (entry.value.startsWith(query) || entry.value.contains(" $query")) {
        prefix.add(id);
      } else {
        matches.add(id);
      }
    }
    return [...prefix, ...matches].take(60).toList();
  }
}

typedef Position = math.Point<double>;
typedef Link = ({int from, int to, int kind});

class MapLayer {
  final Map<int, Position> positions = {};
  final Set<Link> links = {};
  final Map<int, List<StarSystem>> members = {};
}

/// Coordinates stay in double precision until projection. Both layouts share
/// the same IDs, even when a group collapses into one marker.
class StarLayout {
  StarLayout(List<StarSystem> stars, {required bool schematic}) {
    final points = layers[MapLevel.system]!.positions;
    final missing = <int, Map<int, List<StarSystem>>>{};
    for (final star in stars) {
      if (!schematic) {
        points[star.id] = Position(star.x / unit, -star.z / unit);
      } else if (star.hasSchematicX() && star.hasSchematicZ()) {
        points[star.id] = Position(star.schematicX / unit, -star.schematicZ / unit);
      } else {
        final region = missing[star.regionId] ??= {};
        (region[star.constellationId] ??= []).add(star);
      }
    }
    // Lay out uncovered constellations in separate tiles, outside any supplied
    // layout. No synthetic edges are required for disconnected spaces.
    if (missing.isNotEmpty) {
      final left = points.isEmpty ? 0.0 : points.values.map((p) => p.x).reduce(math.max) + 4;
      final regions = missing.keys.toList()..sort();
      final columns = math.sqrt(regions.length).ceil();
      final groups = missing.values.expand((region) => region.values);
      final side = math.sqrt(groups.map((g) => g.length).reduce(math.max)).ceil();
      final across = math.sqrt(missing.values.map((r) => r.length).reduce(math.max)).ceil();
      final pitch = across * (side + 2) + 2;
      for (final (r, region) in regions.indexed) {
        final tiles = missing[region]!;
        final ids = tiles.keys.toList()..sort();
        for (final (i, id) in ids.indexed) {
          final x = left + r % columns * pitch + i % across * (side + 2);
          final y = r ~/ columns * pitch + i ~/ across * (side + 2);
          for (final (j, star) in tiles[id]!.indexed) {
            points[star.id] = Position(x + j % side, (y + j ~/ side).toDouble());
          }
        }
      }
    }
    for (final level in MapLevel.values) {
      final layer = layers[level]!;
      final ids = <int, int>{};
      for (final star in stars) {
        final id = switch (level) {
          MapLevel.region => star.regionId,
          MapLevel.constellation => star.constellationId,
          MapLevel.system => star.id,
        };
        ids[star.id] = id;
        (layer.members[id] ??= []).add(star);
      }
      if (level != MapLevel.system) {
        for (final group in layer.members.entries) {
          final sum = group.value.fold(const Position(0, 0), (p, s) => p + points[s.id]!);
          layer.positions[group.key] = sum * (1 / group.value.length);
        }
      }
      for (final star in stars) {
        final a = ids[star.id]!;
        for (final gate in star.gates) {
          final b = ids[gate.destination];
          if (b == null || a == b) continue;
          layer.links.add((from: math.min(a, b), to: math.max(a, b), kind: gate.kind));
        }
      }
    }
  }

  static const double unit = 1e15;
  final Map<MapLevel, MapLayer> layers = {for (final l in MapLevel.values) l: MapLayer()};
  Map<int, Position> get points => layers[MapLevel.system]!.positions;
}
