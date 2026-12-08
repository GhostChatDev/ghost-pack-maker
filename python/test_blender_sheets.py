"""QA the Blender hero sheets: sizes, frame counts, palette, transparency.

Usage: python3 python/test_blender_sheets.py out-blender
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
check(meta["height_px"] == 64, "hero is 64 px tall")

for name, want in (("idle", 6), ("run", 8)):
    a = meta["animations"][name]
    im = Image.open(os.path.join(OUT, a["file"])).convert("RGBA")
    check(a["frames"] == want, f"{name} has {want} frames in metadata")
    check(im.height == 64 and im.width == a["frame_w"] * want,
          f"{name} strip is {want} cells of {a['frame_w']}x64")
    frames = [im.crop((i * a["frame_w"], 0, (i + 1) * a["frame_w"], 64))
              for i in range(want)]
    counts = [sum(1 for p in f.getdata() if p[3] == 255) for f in frames]
    check(min(counts) > 100, f"{name}: every frame has a visible character")
    check(max(counts) < 3 * min(counts),
          f"{name}: frame sizes stable (shared trim box)")
    cols = {p[:3] for f in frames for p in f.getdata() if p[3]}
    check(cols <= pal, f"{name}: all colours come from the fixed palette")
    alphas = {p[3] for f in frames for p in f.getdata()}
    check(alphas <= {0, 255}, f"{name}: crisp pixel alpha (0 or 255)")
    corners = all(f.getpixel(xy)[3] == 0 for f in frames
                  for xy in ((0, 0), (a["frame_w"] - 1, 0), (0, 63)))
    check(corners, f"{name}: transparent background")
    # frames must really differ (the skeleton moves)
    uniq = {f.tobytes() for f in frames}
    check(len(uniq) >= want - 1, f"{name}: frames actually animate")

prev = Image.open(os.path.join(OUT, "preview_hero.png"))
check(prev.width >= 1000 and prev.height >= 600, "large preview exists")

if FAILS:
    print(f"{len(FAILS)} CHECK(S) FAILED")
    sys.exit(1)
print("ALL SHEET CHECKS PASSED")
