#!/usr/bin/env python3
"""Review fix: the Unity importer must slice sprites with a bottom-centre
pivot, so characters and tiles stand on the ground. The old code used
SpriteAlignment.Center with pivot (0.5, 0.5), which sinks sprites half a
frame into the floor. New test file; the pre-existing test_unity.py stays
untouched. Fails on the old importer.
    python3 python/test_unity_pivot.py out/ruins/mossbound-ruins.zip
"""
import re
import sys
import zipfile


def main(path: str) -> None:
    with zipfile.ZipFile(path) as z:
        cs = z.read("unity/Editor/MossboundImporter.cs").decode("utf-8")
    fails = 0
    if "SpriteAlignment.Center" in cs:
        print("FAIL: importer still uses SpriteAlignment.Center (sprites sink into the floor)")
        fails += 1
    if "SpriteAlignment.BottomCenter" not in cs:
        print("FAIL: importer does not set SpriteAlignment.BottomCenter")
        fails += 1
    if re.search(r"pivot\s*=\s*new Vector2\(0\.5f,\s*0f\)", cs) is None:
        print("FAIL: importer pivot is not bottom-centre (0.5, 0)")
        fails += 1
    if fails == 0:
        print("UNITY PIVOT OK")
        sys.exit(0)
    sys.exit(1)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "out/ruins/mossbound-ruins.zip")
