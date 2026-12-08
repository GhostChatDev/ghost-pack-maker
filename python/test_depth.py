#!/usr/bin/env python3
"""Phase 2 depth: the ruins zip ships parallax layers + scroll factors and
tile normal maps, and the ambient strips are in animations.json.
Usage: python3 python/test_depth.py <mossbound-ruins.zip>
"""
import json
import sys
from zipfile import ZipFile


def main(path: str) -> None:
    with ZipFile(path) as archive:
        names = set(archive.namelist())
        assert "layers.json" in names, "missing layers.json"
        layers = json.loads(archive.read("layers.json"))
        expected = {
            "bg_sunken_far": 0.1, "bg_sunken_mid": 0.3, "bg_sunken_near": 0.6,
            "bg_sunken_fore": 1.15, "bg_court_far": 0.1, "bg_court_mid": 0.3,
            "bg_court_near": 0.6, "bg_court_fore": 1.15,
        }
        assert set(layers) == set(expected), f"layers.json keys wrong: {sorted(layers)}"
        for name, factor in expected.items():
            entry = layers[name]
            assert entry["parallax"] == factor, f"{name}: scroll factor {entry['parallax']} != {factor}"
            assert entry["file"] in names, f"missing layer PNG {entry['file']}"
        atlas = json.loads(archive.read("atlas.json"))
        animations = json.loads(archive.read("animations.json"))
        # background scenes must NOT be in the sprite atlas
        for name in expected:
            assert name not in atlas["frames"], f"{name} should be a standalone layer, not an atlas frame"
        # ambient strips are animations with frames present
        for group, count in {"amb_birds": 4, "amb_leaves": 4, "amb_shimmer": 4, "amb_motes": 3}.items():
            frames = animations[group]["frames"]
            assert frames == [f"{group}_{i:02d}" for i in range(1, count + 1)], f"wrong frames for {group}"
            assert animations[group]["fps"] > 0
        normals = [n for n in atlas["frames"] if n.endswith("_normal")]
        tiles = [n for n in atlas["frames"] if n.startswith("tile_") and not n.endswith("_normal")]
        assert tiles, "no tiles in atlas"
        for tile in tiles:
            assert tile + "_normal" in atlas["frames"], f"tile {tile} has no normal map"
        assert len(normals) == len(tiles), f"{len(normals)} normal maps for {len(tiles)} tiles"
        assert "fx_light_shaft" in atlas["frames"], "missing light shaft sprite"
        guide = archive.read("README.txt").decode("utf-8")
        assert "layers.json" in guide and "parallax" in guide, "README does not explain the layers"
    print(f"DEPTH PACK TEST OK: 8 parallax layers, {len(normals)} normal maps, ambient strips")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python3 python/test_depth.py <mossbound-ruins.zip>")
    main(sys.argv[1])
