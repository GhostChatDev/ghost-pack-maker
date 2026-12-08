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

# The idle blink must be visible: frame 4's closed lid adds dark pixels
# around the eyes. The eye rows are located FROM THE DATA: frame 0's white
# eye dot marks the eye (proportions can change without breaking this); the
# band is dot rows -4/+4, wide enough that +/-3 deg head sway stays inside.
a, im = SHEETS["idle"]
f0 = im.crop((0, 0, a["frame_w"], 96))
dot_rows = [y for y in range(96) for x in range(a["frame_w"])
            if f0.getpixel((x, y))[3] and f0.getpixel((x, y))[:3] == (255, 255, 255)]
check(bool(dot_rows), "idle frame 0 shows the white eye dot near the face")
y0 = max(0, min(dot_rows) - 4) if dot_rows else 42
y1 = min(96, max(dot_rows) + 5) if dot_rows else 52
# The closed lid is a thin dark line: after the ~5x downscale its pixels
# snap to dark browns as well as OUTLINE. Count any near-dark pixel
# (r+g+b <= 180 covers OUTLINE 83 and hair 150; skin 607 and wood 250+ stay
# out), so the lid reads regardless of which dark palette entry it hits.
def dark_face(i):
    f = im.crop((i * a["frame_w"], y0, (i + 1) * a["frame_w"], y1))
    return sum(1 for p in px(f) if p[3] and sum(p[:3]) <= 180)
face_dark = [dark_face(i) for i in range(a["frames"])]
others = sum(v for i, v in enumerate(face_dark) if i != 4) / (a["frames"] - 1)
print(f"eye band rows {y0}-{y1}; dark px per idle frame: {face_dark}")
# A CLOSED lid adds dark pixels (the lid line itself is dark): frame 4 must
# be ABOVE the others (measured margin ~3-4 px). The control render below
# proves the change is the lid, not head sway.
check(face_dark[4] >= others + 2,
      f"idle frame 4 blink closes the eyes ({face_dark[4]} vs ~{others:.0f} dark px)")
# Same-pose comparison at 96px: frame 4 closed vs the control render (same
# pose, eyes open), converted with the same shared box. Head sway and breath
# cancel; only the lid differs. Same +2 threshold, not loosened.
ctl96 = os.path.join(OUT, "idle_04_open_96.png")
if os.path.exists(ctl96):
    op = Image.open(ctl96).convert("RGBA")
    band = op.crop((0, y0, a["frame_w"], y1))
    open_dark = sum(1 for p in px(band) if p[3] and sum(p[:3]) <= 180)
    print(f"same-pose 96px eye band: closed {face_dark[4]} vs open {open_dark}")
    check(face_dark[4] >= open_dark + 2,
          f"blink adds >= 2 dark px vs same pose eyes open ({face_dark[4]} vs {open_dark})")
else:
    check(False, "same-pose 96px control idle_04_open_96.png missing")
check(any(p[3] and p[:3] == (255, 255, 255) for p in px(f0)),
      "idle frame 0 shows the white eye highlight")
check((255, 255, 255) not in {p[:3] for p in px(im.crop((4 * a["frame_w"], y0,
                                                         5 * a["frame_w"], y1))) if p[3]},
      "idle frame 4 hides the white eye dot (lid closed)")
# Control render: frame 4 posed IDENTICALLY but with open eyes (QA_NO_BLINK
# render pass). The dark-pixel drop between the two isolates the lid from
# head sway — if the blink stopped working, the drop is 0 and this fails.
ctl = os.path.join(OUT, "raw", "idle_04_open.png")
if os.path.exists(ctl):
    from PIL import ImageChops  # noqa: E402
    closed = Image.open(os.path.join(OUT, "raw", "idle_04.png")).convert("RGBA")
    opened = Image.open(ctl).convert("RGBA")
    bbox = ImageChops.difference(closed, opened).getbbox()
    check(bbox is not None, "blink changes pixels vs the same pose, eyes open")
    if bbox:
        def dark_in(img):
            # snapped OUTLINE colour: Freestyle anti-aliases the raw line,
            # so near-black matching would miss it (measured -16 vs +17).
            f = img.crop(bbox)
            return sum(1 for p in px(f) if p[3] > 200 and p[:3] == OUTLINE)
        drop = dark_in(closed) - dark_in(opened)
        print(f"blink-only diff bbox {bbox}: dark px closed-minus-open = {drop}")
        check(drop >= 8, "the closed lid adds >= 8 raw dark px (not head sway)")
else:
    check(False, "control render idle_04_open.png missing (QA_NO_BLINK pass)")

if FAILS:
    print(f"{len(FAILS)} CHECK(S) FAILED")
    sys.exit(1)
print("ALL SHEET CHECKS PASSED")
