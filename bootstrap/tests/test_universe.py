from __future__ import annotations

import pytest

from bootstrap.data.workspace.generate.universe import build_universe


def test_universe_keeps_physical_positions_and_directed_gates():
    system = {
        "nameID": 1,
        "regionID": 10,
        "constellationID": 20,
        "center": {"x": 1.2345678912345e17, "y": 0, "z": -3},
        "securityStatus": -0.1234,
    }
    neighbor = {"solarSystemID": 32, "stargateID": 42, "jumpType": 0}
    systems = {31: {**system, "neighbours": [neighbor]}, 32: system}
    regions = {10: {"nameID": 2}}
    constellations = {20: {"nameID": 3, "regionID": 10}}
    data = build_universe(regions, constellations, systems, {"31": {"pos": [0, 9]}})
    a, b = data.systems
    assert a.x == system["center"]["x"]
    assert a.HasField("schematic_x") and a.schematic_x == 0
    assert not b.HasField("schematic_x")
    assert a.gates[0].gate_id == 42 and a.gates[0].destination == 32
    assert not b.gates

    del systems[32]
    with pytest.raises(ValueError, match="31 -> 32"):
        build_universe(regions, constellations, systems, {})
