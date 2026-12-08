"""Phase 3 World checks: every promised piece exists, correct sizes, biomes match.
Run: python3 python/test_world.py out-ruins/pack
"""
import json
import struct
import sys
from pathlib import Path

PACK = Path(sys.argv[1] if len(sys.argv) > 1 else "out-ruins/pack")
atlas = json.loads((PACK / "atlas.json").read_text())
frames = atlas["frames"]
checks = 0
fails = []


def check(ok, msg):
    global checks
    checks += 1
    if not ok:
        fails.append(msg)


def png_size(path):
    data = Path(path).read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", f"{path} is not a PNG"
    w, h = struct.unpack(">II", data[16:24])
    return w, h


TERRAIN_16 = [
    "slope_left", "slope_right",
    "corner_inner_tl", "corner_inner_tr", "corner_inner_bl", "corner_inner_br",
    "corner_outer_tl", "corner_outer_tr",
    "cap_left", "cap_right", "cap_single",
    "column_top", "column_mid", "column_base",
]
WORLD = TERRAIN_16 + ["platform_thin", "arch", "island_small", "island_wide", "island_point"]
SIZES = {n: (16, 16) for n in TERRAIN_16}
SIZES.update({"platform_thin": (16, 8), "arch": (32, 32),
              "island_small": (32, 32), "island_wide": (64, 32), "island_point": (32, 48)})
DECOR = ["bush", "fern", "grass_tuft", "mushroom_pair", "dead_branch",
         "banner_red", "pot_plant", "ivy_strip", "lantern_post"]

# every promised piece exists in the atlas and as a single PNG, correct size
for name in WORLD:
    key = "world_" + name
    check(key in frames, f"{key} missing from atlas.json")
    single = PACK / "singles" / f"{key}.png"
    check(single.exists(), f"{key}.png missing from singles/")
    if key in frames:
        f = frames[key]["frame"]
        want_w, want_h = SIZES[name]
        check((f["w"], f["h"]) == (want_w, want_h),
              f"{key} atlas frame {f['w']}x{f['h']} != {want_w}x{want_h}")
        check(not frames[key]["trimmed"], f"{key} was trimmed; grid alignment lost")
    if single.exists():
        check(png_size(single) == SIZES[name], f"{key}.png wrong pixel size")

# biome sets carry exactly the same shapes as the base set
for biome in ("twilight", "sunlit"):
    for name in WORLD:
        key = biome + "_" + name
        check(key in frames, f"{key} missing from atlas.json")
        if key in frames and ("world_" + name) in frames:
            check(frames[key]["frame"]["w"] == frames["world_" + name]["frame"]["w"]
                  and frames[key]["frame"]["h"] == frames["world_" + name]["frame"]["h"],
                  f"{key} size differs from base piece")

# palettes.json has base plus both biomes as colour maps
pal_path = PACK / "palettes.json"
check(pal_path.exists(), "palettes.json missing")
if pal_path.exists():
    pal = json.loads(pal_path.read_text())
    for biome in ("base", "twilight", "sunlit"):
        check(biome in pal and isinstance(pal[biome], dict) and len(pal[biome]) >= 8,
              f"palettes.json missing/short '{biome}' map")

# decorations exist and have a see-through background (alpha channel PNG, colour type 6)
for name in DECOR:
    key = "decor_" + name
    single = PACK / "singles" / f"{key}.png"
    check(key in frames, f"{key} missing from atlas.json")
    check(single.exists(), f"{key}.png missing from singles/")
    if single.exists():
        data = single.read_bytes()
        check(data[25] == 6, f"{key}.png has no alpha channel (colour type {data[25]})")

# arch has a real hole: transparent pixels inside the opening
arch = PACK / "singles" / "world_arch.png"
if arch.exists():
    import zlib
    data = arch.read_bytes()
    pos, idat = 8, b""
    while pos < len(data):
        ln = struct.unpack(">I", data[pos:pos + 4])[0]
        if data[pos + 4:pos + 8] == b"IDAT":
            idat += data[pos + 8:pos + 8 + ln]
        pos += 12 + ln
    raw = zlib.decompress(idat)
    stride = 32 * 4 + 1
    # un-filter (all rows use filter 0 in our writer; verify per-row byte)
    prev = bytearray(32 * 4)
    hole_clear = 0
    for y in range(32):
        row = bytearray(raw[y * stride + 1:(y + 1) * stride])
        ft = raw[y * stride]
        if ft == 1:
            for i in range(4, len(row)):
                row[i] = (row[i] + row[i - 4]) & 255
        elif ft == 2:
            for i in range(len(row)):
                row[i] = (row[i] + prev[i]) & 255
        elif ft == 3:
            for i in range(len(row)):
                left = row[i - 4] if i >= 4 else 0
                row[i] = (row[i] + ((left + prev[i]) >> 1)) & 255
        elif ft == 4:
            for i in range(len(row)):
                a = row[i - 4] if i >= 4 else 0
                b = prev[i]
                c = prev[i - 4] if i >= 4 else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                row[i] = (row[i] + pr) & 255
        if 16 <= y < 28:
            for x in range(12, 20):
                if row[x * 4 + 3] == 0:
                    hole_clear += 1
        prev = row
    check(hole_clear >= 60, f"arch opening not see-through ({hole_clear} clear pixels)")

print(f"WORLD TESTS: {checks - len(fails)} passed, {len(fails)} failed")
for f in fails:
    print("FAIL:", f)
sys.exit(1 if fails else 0)