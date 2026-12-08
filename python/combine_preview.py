"""Combine the hero and enemy previews into ONE large preview picture.

Usage: python3 python/combine_preview.py out-blender
Stacks preview_hero.png above preview_enemies.png on the same checkerboard,
so the build download has one preview for the whole character set.
"""
import os
import sys

from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "out-blender"


def checker(w, h, s=12):
    im = Image.new("RGB", (w, h), "#2A2A30")
    px = im.load()
    for y in range(h):
        for x in range(w):
            if (x // s + y // s) % 2:
                px[x, y] = (58, 58, 66)
    return im


hero = Image.open(os.path.join(OUT, "preview_hero.png")).convert("RGB")
enemies = Image.open(os.path.join(OUT, "preview_enemies.png")).convert("RGB")
W = max(hero.width, enemies.width)
H = hero.height + enemies.height
assert W >= 1000 and H >= 1000, "combined preview must stay large"
canvas = checker(W, H)
canvas.paste(hero, (0, 0))
canvas.paste(enemies, (0, hero.height))
path = os.path.join(OUT, "preview.png")
canvas.save(path)
print(f"OK: one combined preview {W}x{H} -> {path}")
