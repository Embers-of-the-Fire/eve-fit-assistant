import "package:efa_universe/efa_universe.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  final a = StarSystem(
    id: 1,
    regionId: 10000002,
    constellationId: 20,
    nameId: 100,
    x: 3e15,
    z: -4e15,
    schematicX: 6e15,
    schematicZ: 1e15,
    gates: [Gate(destination: 2, kind: 2)],
  );
  final b = StarSystem(
    id: 2,
    regionId: MapSpace.pochven,
    constellationId: 21,
    nameId: 101,
    x: 2e15,
    z: 3e15,
    gates: [Gate(destination: 1, kind: 2)],
  );
  final c = StarSystem(id: 3, regionId: 11000001, constellationId: 22, nameId: 102);
  final atlas = StarAtlas(Universe(systems: [a, b, c]), {100: "吉他"}, {100: "Jita", 101: "Krai"});

  test("Pochven shares identities across spaces, without leaking external links", () {
    expect(atlas.spaces[MapSpace.known], [a, b]);
    expect(atlas.spaces[MapSpace.wormhole], [c]);
    final pochven = atlas.spaces[MapSpace.pochven]!;
    expect(pochven.single, same(b));
    final layout = StarLayout(pochven, schematic: false);
    expect(layout.points[2], const Position(2, -3));
    expect(layout.layers[MapLevel.system]!.links, isEmpty);
  });

  test("schematic fallback keeps uncovered systems and collapses reciprocal links", () {
    final layout = StarLayout([a, b], schematic: true);
    expect(layout.points[1], const Position(6, -1));
    expect(layout.points[2]!.x, greaterThan(6));
    expect(layout.layers[MapLevel.system]!.links.single, (from: 1, to: 2, kind: 2));
    expect(layout.layers[MapLevel.region]!.links.single, (
      from: a.regionId,
      to: b.regionId,
      kind: 2,
    ));
    expect(StarLayout([a, b], schematic: false).points[1], const Position(3, 4));
  });

  test("search resolves localized names, English aliases and IDs", () {
    expect(atlas.search(" 吉他 "), [1]);
    expect(atlas.search("jiTA"), [1]);
    expect(atlas.search("2").first, 2);
    expect(atlas.names[2], "Krai");
  });
}
