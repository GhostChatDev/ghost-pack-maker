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
OUTLINE = (0x22, 0x1A, 0x17)


def px(f):
    return list(f.getdata())


def diff(a, b):
    return sum(1 for p, q in zip(px(a), px(b)) if p != q)
check(len(pal) == 24, "palette has exactly 24 colours")
check(meta["height_px"] == 96, "hero is 96 px tall")

SHEETS = {}
for name, want in (("idle", 6), ("run", 8)):
    a = meta["animations"][name]
    im = Image.open(os.path.join(OUT, a["file"])).convert("RGBA")
    SHEETS[name] = (a, im)
    check(a["frames"] == want, f"{name} has {want} frames in metadata")
    check(im.height == 96 and im.width == a["frame_w"] * want,
          f"{name} strip is {want} cells of {a['frame_w']}x96")
    frames = [im.crop((i * a["frame_w"], 0, (i + 1) * a["frame_w"], 96))
              for i in range(want)]
    counts = [sum(1 for p in px(f) if p[3] == 255) for f in frames]
    check(min(counts) > 100, f"{name}: every frame has a visible character")
    check(max(counts) < 3 * min(counts),
          f"{name}: frame sizes stable (shared trim box)")
    cols = {p[:3] for f in frames for p in px(f) if p[3]}
    check(cols <= pal, f"{name}: all colours come from the fixed palette")
    oc = [sum(1 for p in px(f) if p[3] and p[:3] == OUTLINE) for f in frames]
    check(min(oc) >= 80, f"{name}: dark outline present in every frame")
    alphas = {p[3] for f in frames for p in px(f)}
    check(alphas <= {0, 255}, f"{name}: crisp pixel alpha (0 or 255)")
    corners = all(f.getpixel(xy)[3] == 0 for f in frames
                  for xy in ((0, 0), (a["frame_w"] - 1, 0), (0, 95)))
    check(corners, f"{name}: transparent background")
    # frames must really differ (the skeleton moves): ALL unique, every
    # consecutive pair (and the loop wrap) visibly changed, not sub-pixel.
    uniq = {f.tobytes() for f in frames}
    check(len(uniq) == want, f"{name}: every frame is unique")
    steps = [diff(frames[i], frames[(i + 1) % want]) for i in range(want)]
    check(min(steps) >= 8,
          f"{name}: every step incl. loop wrap changes >= 8 pixels")
    check(max(steps) <= 4 * min(steps),
          f"{name}: loop closes smoothly (no jump back to frame 0)")

# idle and run share one trim box: same cell width, same ground line.
check(SHEETS["idle"][0]["frame_w"] == SHEETS["run"][0]["frame_w"],
      "idle and run share one cell size (one scale, no size jump)")


def bottom(f):
    w, h = f.size
    p = f.load()
    for y in range(h - 1, -1, -1):
        if any(p[x, y][3] for x in range(w)):
            return y
    return -1


bots = {name: [bottom(im.crop((i * a["frame_w"], 0, (i + 1) * a["frame_w"], 96)))
               for i in range(a["frames"])]
        for name, (a, im) in SHEETS.items()}
spread = max(v for vs in bots.values() for v in vs) - \
    min(v for vs in bots.values() for v in vs)
check(spread <= 1, "idle and run stand on the same ground line")

prev = Image.open(os.path.join(OUT, "preview_hero.png"))
check(prev.width >= 1000 and prev.height >= 600, "large preview exists")

# The idle blink must be visible: frame 4's closed lid removes eye pixels
# from the FACE band. The face sits at z~0.8 of the ~1.6-tall trim box, so
# its eyes are near rows 38-58 of the 96px cell (rows 0-32 are the staff
# hook and lantern). One eye is visible in side view (~5-8 dark px), so the
# honest threshold is a drop of >= 3 dark px vs the mean of the other frames.
a, im = SHEETS["idle"]
face_dark = []
for i in range(a["frames"]):
    f = im.crop((i * a["frame_w"], 38, (i + 1) * a["frame_w"], 58))
    face_dark.append(sum(1 for p in px(f) if p[3] and p[:3] == OUTLINE))
others = sum(v for i, v in enumerate(face_dark) if i != 4) / (a["frames"] - 1)
print(f"face-band dark px per idle frame: {face_dark}")
check(face_dark[4] <= others - 3,
      f"idle frame 4 blink closes the eyes ({face_dark[4]} vs ~{others:.0f} dark px)")

if FAILS:
    print(f"{len(FAILS)} CHECK(S) FAILED")
    sys.exit(1)
print("ALL SHEET CHECKS PASSED")
