"""Turn Blender enemy raw renders into pixel-art sheets + one lineup preview.

Usage: python3 python/enemy_sheets.py out-blender
Reads out-blender/raw/<char>_<anim>_##.png (512px, transparent). Per character
ONE shared trim box across its animations (same scale and anchor), snapped to
the fixed 24-colour pack palette. Sizes follow the character sheet lineup:
golem 128px tall (bigger than the 96px hero), crawler 48px, moth 64px.
"""
import json
import os
import sys

from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "out-blender"
RAW = os.path.join(OUT, "raw")

PALETTE = [
    "#221A17", "#B85828", "#8E3F1C", "#D97B3F", "#F4C39A", "#D19A6E",
    "#5C3A24", "#8C5B3C", "#5F3D28", "#3A3A44", "#FFDF80", "#FFF3B0",
    "#FFA93A", "#4A3A2E", "#A6A492", "#757566", "#6E7E3D", "#6A6340",
    "#C93038", "#F5E6B8", "#FFFFFF", "#14100E", "#5A5A52", "#C9A876",
]
assert len(PALETTE) == 24
PAL = [tuple(int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) for h in PALETTE]
CHARS = {"golem": ({"idle": 6, "walk": 6}, 128),
         "crawler": ({"idle": 6, "scuttle": 8}, 48),
         "moth": ({"fly": 6}, 64)}


def snap(px):
    r, g, b = px[:3]
    return min(PAL, key=lambda c: (c[0] - r) ** 2 + (c[1] - g) ** 2 + (c[2] - b) ** 2)


def read_raw(char, anim, n):
    imgs = []
    for i in range(n):
        p = os.path.join(RAW, f"{char}_{anim}_{i:02d}.png")
        assert os.path.exists(p), f"missing raw frame {p}"
        imgs.append(Image.open(p).convert("RGBA"))
    return imgs


def shared_box(anims):
    box = None
    for imgs in anims.values():
        for im in imgs:
            a = im.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
            bb = a.getbbox()
            assert bb, "a frame rendered empty"
            box = bb if box is None else (min(box[0], bb[0]), min(box[1], bb[1]),
                                          max(box[2], bb[2]), max(box[3], bb[3]))
    return box


def load_anim(imgs, box, h):
    bw, bh = box[2] - box[0], box[3] - box[1]
    scale = h / bh
    cw = max(1, round(bw * scale)) + 4  # 2px breathing room each side
    frames = []
    for im in imgs:
        small = im.crop(box).resize((max(1, round(bw * scale)), h), Image.BOX)
        cell = Image.new("RGBA", (cw, h), (0, 0, 0, 0))
        cell.paste(small, ((cw - small.width) // 2, 0))
        out = Image.new("RGBA", cell.size, (0, 0, 0, 0))
        src, dst = cell.load(), out.load()
        for y in range(h):
            for x in range(cw):
                p = src[x, y]
                if p[3] >= 128:
                    dst[x, y] = (*snap(p), 255)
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
    used = set()
    all_sheets = {}
    meta = {}
    for char, (anims, h) in CHARS.items():
        raw = {a: read_raw(char, a, n) for a, n in anims.items()}
        box = shared_box(raw)
        meta[char] = {"height_px": h, "animations": {}}
        all_sheets[char] = {}
        for anim, n in anims.items():
            frames = load_anim(raw[anim], box, h)
            cw = frames[0].width
            assert all(f.size == (cw, h) for f in frames)
            strip = Image.new("RGBA", (cw * n, h), (0, 0, 0, 0))
            for i, f in enumerate(frames):
                strip.paste(f, (i * cw, 0))
                for p in f.getdata():
                    if p[3]:
                        used.add(p[:3])
            path = os.path.join(OUT, f"{char}_{anim}.png")
            strip.save(path)
            all_sheets[char][anim] = frames
            meta[char]["animations"][anim] = {
                "frames": n, "frame_w": cw, "frame_h": h,
                "file": os.path.basename(path), "loop": True,
                "fps": 8 if anim == "idle" else 12}
    assert len(used) <= 24, f"{len(used)} colours after snapping"
    assert all(c in PAL for c in used)

    # One large preview: every animation on its own checkerboard row, x4,
    # bottom-aligned like the character lineup sheet.
    Z = 4
    pad = 16
    rows = [(c, a, fs) for c, d in all_sheets.items() for a, fs in d.items()]
    W = pad * 2 + max(sum(f.width for f in fs) for _, _, fs in rows) * Z
    H = pad + sum(max(f.height for f in fs) * Z + pad for _, _, fs in rows)
    prev = checker(W, H, 12)
    y = pad
    for char, anim, frames in rows:
        rh = max(f.height for f in frames) * Z
        x = pad
        for f in frames:
            big = f.resize((f.width * Z, f.height * Z), Image.NEAREST)
            prev.paste(big, (x, y + rh - big.height), big)
            x += f.width * Z
        y += rh + pad
    prev.save(os.path.join(OUT, "preview_enemies.png"))

    meta_all = {"characters": meta, "palette": PALETTE, "colours_used": len(used)}
    with open(os.path.join(OUT, "enemy_sheets.json"), "w") as f:
        json.dump(meta_all, f, indent=1)
    print(f"OK: golem 6+6, crawler 6+8, moth 6 frames; {len(used)}/24 colours")
    print(f"sheets + preview_enemies.png in {OUT}/")


if __name__ == "__main__":
    main()
