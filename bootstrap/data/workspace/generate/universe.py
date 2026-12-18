"""Build the offline star map from the selected workspace's two resource indexes."""

from __future__ import annotations

import asyncio
import json
import math
import sys

from pathlib import Path
from typing import TYPE_CHECKING
from typing import Any

import aiofiles
import yaml

from bootstrap.data.schema import universe_pb2
from bootstrap.log import info


if TYPE_CHECKING:
    from bootstrap.data.workspace.generate.data import GeneratorDatasource


_LOADER = Path(__file__).resolve().parents[4] / "tools/eve-schema-loader"
_COORDINATES = "app:/bin64/packages/evemap/overriddenCoordinates.json"


def decode(schema: bytes, binary: bytes) -> dict[int, Any]:
    # The submodule uses top-level sibling imports. Limit its search path to import time.
    if not (_LOADER / "binaryLoader.py").is_file():
        raise FileNotFoundError("Initialize the tools/eve-schema-loader submodule")
    sys.path.insert(0, str(_LOADER))
    try:
        import binaryLoader
        import convert
    finally:
        sys.path.pop(0)
    root = binaryLoader.LoadFromString(binary, yaml.safe_load(schema))
    return convert.convert_to_serializable(root)


def build_universe(
    regions: dict[int, Any],
    constellations: dict[int, Any],
    systems: dict[int, Any],
    coordinates: dict[str, Any],
) -> universe_pb2.Universe:
    result = universe_pb2.Universe()
    for records, output in ((regions, result.regions), (constellations, result.constellations)):
        for key, record in sorted(records.items()):
            output.add(id=key, name_id=record["nameID"])

    for key, record in sorted(systems.items()):
        region = record["regionID"]
        constellation = record["constellationID"]
        if region not in regions or constellations.get(constellation, {}).get("regionID") != region:
            raise ValueError(f"Invalid region/constellation for system {key}")
        center = record["center"]
        star = result.systems.add(
            id=key,
            name_id=record["nameID"],
            region_id=region,
            constellation_id=constellation,
            security=record["securityStatus"],
            x=center["x"],
            y=center["y"],
            z=center["z"],
            faction_id=record.get("factionID"),
            wormhole_class=record.get("wormholeClassID"),
        )
        if override := coordinates.get(str(key)):
            star.schematic_x, star.schematic_z = override["pos"]
        values = (star.x, star.y, star.z, star.security, star.schematic_x, star.schematic_z)
        if not all(map(math.isfinite, values)):
            raise ValueError(f"Non-finite map data for system {key}")
        for neighbor in record.get("neighbours", []):
            destination = neighbor["solarSystemID"]
            if destination not in systems:
                raise ValueError(f"Unknown gate destination {key} -> {destination}")
            star.gates.add(
                destination=destination,
                gate_id=neighbor["stargateID"],
                kind=neighbor["jumpType"],
            )
    return result


async def generate(data: GeneratorDatasource) -> None:
    async def read(name: str) -> bytes:
        resource = data.resources.res.get_resource(f"res:/staticdata/{name}")
        if resource is None:
            raise FileNotFoundError(name)
        async with resource.open() as stream:
            return await stream.read()

    async def load(name: str) -> dict[int, Any]:
        return decode(*await asyncio.gather(read(f"{name}.schema"), read(f"{name}.static")))

    coordinates = {}
    resource = data.resources.app.get_resource(_COORDINATES)
    if resource is not None:
        async with resource.open() as stream:
            coordinates = json.loads(await stream.read())
    records = await asyncio.gather(load("regions"), load("constellations"), load("systems"))
    universe = build_universe(*records, coordinates)
    async with aiofiles.open(data.paths.static_root_path / "universe.pb2", "wb") as stream:
        await stream.write(universe.SerializeToString())
    info(f"Generated universe with {len(universe.systems)} systems.")
