#!/usr/bin/env python3
"""Check the generated ruins pack's expected contents and animation frames."""
import json
import sys
from zipfile import ZipFile


def main(path: str) -> None:
    expected_counts = {
        "wanderer_idle": 4,
        "wanderer_run": 6,
        "wanderer_jump": 1,
        "wanderer_fall": 1,
        "wanderer_hurt": 1,
        "wanderer_attack": 4,
    }
    with ZipFile(path) as archive:
        names = set(archive.namelist())
        assert archive.testzip() is None, "corrupt zip"
        atlas = json.loads(archive.read("atlas.json"))
        animations = json.loads(archive.read("animations.json"))
        for name in ("tile_stone", "tile_dark_stone", "ground_middle", "platform_middle", "decor_fern"):
            assert name in atlas["frames"], f"missing {name}"
            assert f"singles/{name}.png" in names, f"missing single image for {name}"
        for group, count in expected_counts.items():
            animation = animations[group]
            expected = [f"{group}_{i:02d}" for i in range(1, count + 1)]
            assert animation["frames"] == expected, f"incorrect frames for {group}"
            assert animation["fps"] > 0, f"invalid speed for {group}"
            assert animation["loop"] == (group not in {"wanderer_jump", "wanderer_hurt", "wanderer_attack"})
            for frame in expected:
                assert frame in atlas["frames"], f"missing atlas frame {frame}"
                assert f"singles/{frame}.png" in names, f"missing single image for {frame}"
        guide = archive.read("README.txt").decode("utf-8")
        assert "32x32" in guide and "animations.json" in guide, "missing character usage"
    print("RUINS TEST OK: terrain, decorations and all six character animations are included")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python3 python/test_ruins.py <pack.zip>")
    main(sys.argv[1])
