"""QA the Blender enemy sheets: sizes, frame counts, palette, motion.

Usage: python3 python/test_enemy_sheets.py out-blender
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


meta = json.load(open(os.path.join(OUT, "enemy_sheets.json")))
pal = {tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
       for h in meta["palette"]}
check(len(pal) == 24, "palette has exactly 24 colours")
check(meta["colours_used"] <= 24, "all sheets together stay inside 24 colours")

CHARS = {"golem": ({"idle": 6, "walk": 6}, 128),
         "crawler": ({"idle": 6, "scuttle": 8}, 48),
         "moth": ({"fly": 6}, 64)}


def px(f):
    return list(f.getdata())


def diff(a, b):
    return sum(1 for p, q in zip(px(a), px(b)) if p != q)


def bottom(f):
    w, h = f.size
    p = f.load()
    for y in range(h - 1, -1, -1):
        if any(p[x, y][3] for x in range(w)):
            return y
    return -1


for char, (anims, h) in CHARS.items():
    cm = meta["characters"][char]
    check(cm["height_px"] == h, f"{char} is {h} px tall")
    sheets = {}
    for anim, want in anims.items():
        a = cm["animations"][anim]
        im = Image.open(os.path.join(OUT, a["file"])).convert("RGBA")
        sheets[anim] = a
        check(a["frames"] == want, f"{char} {anim} has {want} frames")
        check(im.height == h and im.width == a["frame_w"] * want,
              f"{char} {anim} strip is {want} cells of {a['frame_w']}x{h}")
        frames = [im.crop((i * a["frame_w"], 0, (i + 1) * a["frame_w"], h))
                  for i in range(want)]
        counts = [sum(1 for p in px(f) if p[3] == 255) for f in frames]
        check(min(counts) > 60, f"{char} {anim}: every frame has a visible body")
        check(max(counts) < 3 * min(counts),
              f"{char} {anim}: frame sizes stable (shared trim box)")
        cols = {p[:3] for f in frames for p in px(f) if p[3]}
        check(cols <= pal, f"{char} {anim}: colours from the fixed palette")
        oc = [sum(1 for p in px(f) if p[3] and p[:3] == (0x22, 0x1A, 0x17))
              for f in frames]
        check(min(oc) >= 30, f"{char} {anim}: dark outline in every frame")
        alphas = {p[3] for f in frames for p in px(f)}
        check(alphas <= {0, 255}, f"{char} {anim}: crisp pixel alpha (0 or 255)")
        corners = all(f.getpixel(xy)[3] == 0 for f in frames
                      for xy in ((0, 0), (a["frame_w"] - 1, 0)))
        check(corners, f"{char} {anim}: transparent background")
        uniq = {f.tobytes() for f in frames}
        check(len(uniq) == want, f"{char} {anim}: every frame is unique (rig moves)")
        steps = [diff(frames[i], frames[(i + 1) % want]) for i in range(want)]
        check(min(steps) >= 6,
              f"{char} {anim}: every step incl. loop wrap changes >= 6 pixels")
        check(max(steps) <= 4 * min(steps),
              f"{char} {anim}: loop closes smoothly")
        if char != "moth":  # the moth flies: no ground line to hold
            bots = [bottom(f) for f in frames]
            check(max(bots) - min(bots) <= 2,
                  f"{char} {anim}: feet stay on one ground line")
    ws = {a["frame_w"] for a in sheets.values()}
    check(len(ws) == 1, f"{char}: all animations share one cell size")

# Character identity checks, measured from the sheets themselves.
def strip(char, anim):
    a = meta["characters"][char]["animations"][anim]
    return Image.open(os.path.join(OUT, a["file"])).convert("RGBA"), a


gim, ga = strip("golem", "idle")
gf = gim.crop((0, 0, ga["frame_w"], 128))
gcols = {p[:3] for p in px(gf) if p[3]}
check((0x6E, 0x7E, 0x3D) in gcols, "golem wears moss green")
check((0xFF, 0xA9, 0x3A) in gcols, "golem has amber glow (eyes + chest rune)")
ember = sum(1 for p in px(gf) if p[3] and p[:3] == (0xFF, 0xA9, 0x3A))
check(ember >= 12, f"golem rune + eyes read at pixel size ({ember} amber px)")
# the rune must be on the CHEST, not just the eyes: amber below row 64
chest_amber = sum(1 for y in range(64, 128) for x in range(ga["frame_w"])
                  if gf.getpixel((x, y))[3] and gf.getpixel((x, y))[:3] == (0xFF, 0xA9, 0x3A))
check(chest_amber >= 8, f"golem chest rune visible ({chest_amber} amber px below row 64)")

cim, ca = strip("crawler", "idle")
cf = cim.crop((0, 0, ca["frame_w"], 48))
red = sum(1 for p in px(cf) if p[3] and p[:3] == (0xC9, 0x30, 0x38))
check(red >= 4, f"crawler has red eyes ({red} red px)")
check(ca["frame_w"] > 48, "crawler is wider than tall (low bug shape)")

mim, ma = strip("moth", "fly")
mf = mim.crop((0, 0, ma["frame_w"], 64))
mcols = {p[:3] for p in px(mf) if p[3]}
check((0xF5, 0xE6, 0xB8) in mcols, "moth has cream wings")
hot = sum(1 for p in px(mf) if p[3] and p[:3] in {(0xFF, 0xF3, 0xB0), (0xFF, 0xDF, 0x80)})
check(hot >= 8, f"moth abdomen glows ({hot} glow px)")
# wing flap: the top half of the moth changes a lot between frames
def top_diff(i, j):
    a = mf if i == 0 else mim.crop((i * ma["frame_w"], 0, (i + 1) * ma["frame_w"], 64))
    b = mim.crop((j * ma["frame_w"], 0, (j + 1) * ma["frame_w"], 64))
    return diff(a.crop((0, 0, a.width, 32)), b.crop((0, 0, b.width, 32)))
flap = max(top_diff(i, (i + 1) % 6) for i in range(6))
check(flap >= 30, f"moth wings visibly flap ({flap} px change in top half)")

prev = Image.open(os.path.join(OUT, "preview_enemies.png"))
check(prev.width >= 1000 and prev.height >= 1000, "large lineup preview exists")

if FAILS:
    print(f"{len(FAILS)} CHECK(S) FAILED")
    sys.exit(1)
print("ALL ENEMY SHEET CHECKS PASSED")
