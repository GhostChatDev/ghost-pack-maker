#!/usr/bin/env python3
"""The painted style ships beside the pixel one: layers/painted/ PNGs +
painted.json with real sizes and parallax factors. Run on the built zip:
    python3 python/test_painted.py out/ruins/mossbound-ruins.zip
Fails if a file is missing, a size is wrong, or the painted art leaked into
the pixel atlas (the styles must stay separate)."""
import io
import json
import struct
import sys
import zipfile

LAYERS = {"paint_far": 0.1, "paint_mid": 0.3, "paint_near": 0.6, "paint_fore": 1.15}
PIECES = ["paint_tree_big", "paint_tree_small", "paint_bush", "paint_root_arch", "paint_glow_patch"]

checks = 0
failed = 0


def check(ok: bool, what: str) -> None:
    global checks, failed
    checks += 1
    if not ok:
        failed += 1
        print("FAIL: " + what)


def png_size(data: bytes) -> tuple[int, int]:
    # PNG IHDR width/height live at bytes 16..24.
    w, h = struct.unpack(">II", data[16:24])
    return w, h


def main(path: str) -> None:
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        check("painted.json" in names, "painted.json in the zip")
        meta = json.loads(z.read("painted.json"))
        atlas = json.loads(z.read("atlas.json"))
        expected = list(LAYERS) + PIECES
        check(sorted(meta) == sorted(expected), "painted.json lists exactly the 9 painted images")
        for n in expected:
            entry = meta.get(n, {})
            rel = entry.get("file", "")
            check(rel == "layers/painted/%s.png" % n, "%s points into layers/painted/" % n)
            check(rel in names, "%s PNG in the zip" % n)
            if rel in names:
                w, h = png_size(z.read(rel))
                check(entry.get("width") == w and entry.get("height") == h,
                      "%s size in painted.json matches the PNG (%dx%d)" % (n, w, h))
            check(n not in atlas["frames"], "%s stays out of the pixel atlas" % n)
        for n, factor in LAYERS.items():
            check(meta.get(n, {}).get("parallax") == factor, "%s parallax %s" % (n, factor))
            w, h = png_size(z.read(meta[n]["file"]))
            if n == "paint_fore":
                check((w, h) == (640, 80), "painted foreground is 640x80")
            else:
                check((w, h) == (640, 360), "%s is a 640x360 scene" % n)
        for n in PIECES:
            check(meta.get(n, {}).get("parallax") is None, "%s is a piece, no scroll factor" % n)
        readme = z.read("README.txt").decode()
        check("painted" in readme.lower(), "README explains the painted style")
    print("PAINTED TESTS: %d checks, %d failed" % (checks, failed))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "out/ruins/mossbound-ruins.zip")
