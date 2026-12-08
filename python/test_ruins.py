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
    for enemy in ("sentry", "wisp", "bruiser"):
        for action in ("idle", "run", "attack", "hurt"):
            expected_counts[f"enemy_{enemy}_{action}"] = 1 if action == "hurt" else 4
    one_shots = {"wanderer_jump", "wanderer_hurt", "wanderer_attack"}
    one_shots.update(f"enemy_{enemy}_{action}" for enemy in ("sentry", "wisp", "bruiser") for action in ("attack", "hurt"))
    with ZipFile(path) as archive:
        names = set(archive.namelist())
        assert {"atlas.png", "atlas.json", "animations.json", "README.txt", "LICENSE.txt"} <= names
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
            assert animation["loop"] == (group not in one_shots), f"incorrect loop setting for {group}"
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
