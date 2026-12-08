"""Turn Blender raw renders into pixel-art sprite sheets + one large preview.

Usage: python3 python/sprite_sheets.py out-blender
Reads out-blender/raw/<anim>_##.png (512px, transparent), trims each animation
to ONE shared box across all animations (same scale and ground anchor in
idle and run), scales the character to 64px tall (area downscale keeps the
outline connected), snaps every pixel to the fixed 24-colour pack palette, writes
horizontal strips, a checkerboard preview and QA-checked metadata.
"""
import json
import math
import os
import sys

from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "out-blender"
RAW = os.path.join(OUT, "raw")

# The fixed pack palette: 24 colours, shared by hero and enemies.
PALETTE = [
    "#221A17", "#B85828", "#8E3F1C", "#D97B3F", "#F4C39A", "#D19A6E",
    "#5C3A24", "#8C5B3C", "#5F3D28", "#3A3A44", "#FFDF80", "#FFF3B0",
    "#FFA93A", "#4A3A2E", "#A6A492", "#757566", "#6E7E3D", "#6A6340",
    "#C93038", "#F5E6B8", "#FFFFFF", "#14100E", "#5A5A52", "#C9A876",
]
assert len(PALETTE) == 24
PAL = [tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) for h in PALETTE]
HERO_H = 96
ANIMS = {"idle": 6, "run": 8}
GLOW_HOT = (0xFF, 0xF3, 0xB0)   # lantern flame core: glow centre marker
GLOW_IN = (0xFF, 0xA9, 0x3A)    # ember ring
GLOW_OUT = (0xFF, 0xDF, 0x80)   # warm outer ring
GLOW_MARGIN = 80                # raw px of extra room right of the lantern


def snap(px):
    r, g, b = px[:3]
    best = min(PAL, key=lambda c: (c[0] - r) ** 2 + (c[1] - g) ** 2 + (c[2] - b) ** 2)
    return best


def read_raw(name, n):
    imgs = []
    for i in range(n):
        p = os.path.join(RAW, f"{name}_{i:02d}.png")
        assert os.path.exists(p), f"missing raw frame {p}"
        imgs.append(Image.open(p).convert("RGBA"))
    return imgs


def shared_box(anims):
    """ONE trim box across every animation: idle and run keep the same scale,
    the same ground line and the same character centre in their cells."""
    box = None
    for imgs in anims.values():
        for im in imgs:
            a = im.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
            bb = a.getbbox()
            assert bb, "a frame rendered empty"
            box = bb if box is None else (min(box[0], bb[0]), min(box[1], bb[1]),
                                          max(box[2], bb[2]), max(box[3], bb[3]))
    return box


def lantern_glow(cell, k=1.0):
    """Warm pixel-art glow: two checkerboard-dithered rings around the flame,
    drawn only on empty pixels so the character and outline stay untouched."""
    px = cell.load()
    pts = [(x, y) for y in range(cell.height) for x in range(cell.width)
           if px[x, y][3] and px[x, y][:3] == GLOW_HOT]
    if not pts:
        return
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    fr = max(math.hypot(x - cx, y - cy) for x, y in pts)  # flame radius
    r1, r2, r3 = fr + 4 * k, fr + 8 * k, fr + 12 * k
    for y in range(cell.height):
        for x in range(cell.width):
            if px[x, y][3]:
                continue
            d = math.hypot(x - cx, y - cy)
            if d <= r3 and (x + y) % 2 == 0:
                c = GLOW_IN if d <= r1 else (GLOW_OUT if d <= r2 else GLOW_IN)
                if d > r2 and (x % 4 or y % 4):  # outer ring: sparser dither
                    continue
                px[x, y] = (*c, 255)


def load_anim(imgs, box, hero_h=HERO_H):
    w, h = box[2] - box[0], box[3] - box[1]
    scale = hero_h / h
    # extra room on the right so the lantern glow rings are never clipped
    box2 = (box[0], box[1], box[2] + GLOW_MARGIN, box[3])
    w2 = box2[2] - box2[0]
    cw = max(1, round(w2 * scale)) + 4  # 2px breathing room each side
    frames = []
    for im in imgs:
        crop = im.crop(box2)
        # BOX averages source pixels, so the ~1px outline survives the ~5x
        # downscale instead of being sampled away like NEAREST did.
        small = crop.resize((max(1, round(w2 * scale)), hero_h), Image.BOX)
        cell = Image.new("RGBA", (cw, hero_h), (0, 0, 0, 0))
        cell.paste(small, ((cw - small.width) // 2, 0))
        out = Image.new("RGBA", cell.size, (0, 0, 0, 0))
        src, dst = cell.load(), out.load()
        for y in range(cell.height):
            for x in range(cell.width):
                p = src[x, y]
                if p[3] >= 128:
                    dst[x, y] = (*snap(p), 255)
        lantern_glow(out, hero_h / HERO_H)
        frames.append(out)
    return frames


def checker(w, h, s=8):
    im = Image.new("RGB", (w, h), "#2A2A30")
    px = im.load()
    for y in range(h):
        for x in range(w):
            if (x // s + y // s) % 2:
                px[x, y] = (58, 58, 66)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    sheets, meta = {}, {}
    used = set()
    raw = {name: read_raw(name, n) for name, n in ANIMS.items()}
    box = shared_box(raw)
    for name, n in ANIMS.items():
        frames = load_anim(raw[name], box)
        cw = frames[0].width
        assert all(f.size == (cw, HERO_H) for f in frames)
        strip = Image.new("RGBA", (cw * n, HERO_H), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(f, (i * cw, 0))
            for p in f.getdata():
                if p[3]:
                    used.add(p[:3])
        path = os.path.join(OUT, f"hero_{name}.png")
        strip.save(path)
        sheets[name] = frames
        meta[name] = {"frames": n, "frame_w": cw, "frame_h": HERO_H,
                      "file": os.path.basename(path), "loop": True,
                      "fps": 8 if name == "idle" else 12}
    # The brief's game size: the SAME renders exported at 64 px tall too.
    # The 96 px strips above stay as the QA master for the blink tests.
    meta64 = {}
    for name, n in ANIMS.items():
        frames = load_anim(raw[name], box, 64)
        cw = frames[0].width
        assert all(f.size == (cw, 64) for f in frames)
        strip = Image.new("RGBA", (cw * n, 64), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(f, (i * cw, 0))
            for p in f.getdata():
                if p[3]:
                    used.add(p[:3])
        path = os.path.join(OUT, f"hero_{name}_64.png")
        strip.save(path)
        meta64[name] = {"frames": n, "frame_w": cw, "frame_h": 64,
                        "file": os.path.basename(path), "loop": True,
                        "fps": 8 if name == "idle" else 12}
    assert len(used) <= 24, f"{len(used)} colours after snapping"
    assert all(c in PAL for c in used)

    # Same-pose blink control at 96px: convert raw/idle_04_open.png with the
    # SAME shared box, so the QA test can compare closed vs open on one pose
    # (head sway and breath cancel out).
    ctl = os.path.join(RAW, "idle_04_open.png")
    if os.path.exists(ctl):
        cell = load_anim([Image.open(ctl).convert("RGBA")], box)[0]
        cell.save(os.path.join(OUT, "idle_04_open_96.png"))

    # One large preview: each animation on its own checkerboard row, x6.
    Z = 6
    cw = max(f.width for fs in sheets.values() for f in fs)
    nmax = max(len(fs) for fs in sheets.values())
    pad = 16
    W = pad * 2 + cw * Z * nmax
    H = pad * 3 + HERO_H * Z * len(sheets)
    prev = checker(W, H, 12)
    for r, (name, frames) in enumerate(sheets.items()):
        y = pad + r * (HERO_H * Z + pad)
        for i, f in enumerate(frames):
            big = f.resize((f.width * Z, HERO_H * Z), Image.NEAREST)
            prev.paste(big, (pad + i * cw * Z, y), big)
    prev.save(os.path.join(OUT, "preview_hero.png"))

    meta_all = {"character": "lantern keeper (original)", "height_px": HERO_H,
                "palette": PALETTE, "colours_used": len(used), "animations": meta,
                "animations_64": meta64}
    with open(os.path.join(OUT, "sheets.json"), "w") as f:
        json.dump(meta_all, f, indent=1)
    print(f"OK: idle 6 + run 8 frames, {HERO_H}px tall, {len(used)}/24 colours")
    print(f"sheets + preview_hero.png in {OUT}/")


if __name__ == "__main__":
    main()
