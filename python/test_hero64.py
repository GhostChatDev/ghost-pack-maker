"""QA the 64px hero sheets (the brief's game size).

Usage: python3 python/test_hero64.py out-blender
Fails (exit 1) if any check breaks, so CI stops before the artifact upload.
"""
import json
import os
import sys

from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "out-blender"
FAILS = []


def check(ok, msg):
    print(("PASS: " if ok else "FAIL: ") + msg)
    if not ok:
        FAILS.append(msg)


meta = json.load(open(os.path.join(OUT, "sheets.json")))
pal = {tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
       for h in meta["palette"]}
check(len(pal) == 24, "palette has exactly 24 colours")
check("animations_64" in meta, "64px export exists in metadata")

WIDTHS = {}
for name, want in (("idle", 6), ("run", 8)):
    a = meta["animations_64"][name]
    im = Image.open(os.path.join(OUT, a["file"])).convert("RGBA")
    check(a["frames"] == want and a["frame_h"] == 64,
          f"{name}_64: {want} frames, 64 px tall in metadata")
    check(im.height == 64 and im.width == a["frame_w"] * want,
          f"{name}_64 strip is {want} cells of {a['frame_w']}x64")
    WIDTHS[name] = a["frame_w"]
    frames = [im.crop((i * a["frame_w"], 0, (i + 1) * a["frame_w"], 64))
              for i in range(want)]
    counts = [sum(1 for p in f.getdata() if p[3] == 255) for f in frames]
    check(min(counts) > 60, f"{name}_64: every frame has a visible character")
    cols = {p[:3] for f in frames for p in f.getdata() if p[3]}
    check(cols <= pal, f"{name}_64: all colours from the fixed 24-colour palette")
    oc = [sum(1 for p in f.getdata()
              if p[3] and p[:3] == (0x22, 0x1A, 0x17)) for f in frames]
    check(min(oc) >= 30, f"{name}_64: dark outline in every frame")
    alphas = {p[3] for f in frames for p in f.getdata()}
    check(alphas <= {0, 255}, f"{name}_64: crisp pixel alpha (0 or 255)")
    corners = all(f.getpixel(xy)[3] == 0 for f in frames
                  for xy in ((0, 0), (a["frame_w"] - 1, 0), (0, 63)))
    check(corners, f"{name}_64: transparent background")
    check(len({f.tobytes() for f in frames}) == want,
          f"{name}_64: every frame is unique (rig moves)")
    steps = [sum(1 for p, q in zip(frames[i].getdata(),
                                   frames[(i + 1) % want].getdata()) if p != q)
             for i in range(want)]
    check(min(steps) >= 4,
          f"{name}_64: every step incl. loop wrap changes >= 4 pixels")
    check(max(steps) <= 5 * min(steps),
          f"{name}_64: loop closes smoothly")

check(WIDTHS["idle"] == WIDTHS["run"],
      "idle and run share one 64px cell size (one scale)")
check(WIDTHS["idle"] < meta["animations"]["idle"]["frame_w"],
      "64px cells are smaller than the 96px master (real downscale)")

if FAILS:
    print(f"{len(FAILS)} CHECK(S) FAILED")
    sys.exit(1)
print("ALL 64PX HERO CHECKS PASSED")
