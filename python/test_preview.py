#!/usr/bin/env python3
"""Prove the preview keeps true proportions: every sprite is scaled by the same
factor, so a 32px character is twice the drawn size of a 16px tile.
Fails on the old preview code that forced every image into a 64x64 box.
Usage: python3 python/test_preview.py <out/ruins folder>
"""
import json
import sys
from PIL import Image

SCALE = 4
COLS = 6


def main(folder: str) -> None:
    atlas = json.load(open(f"{folder}/pack/atlas.json"))
    frames = atlas["frames"]
    preview = Image.open(f"{folder}/preview.png").convert("RGB")
    # Same rule as the builder: wide scenes (bg_) and overlays bigger than 64px
    # (the light shaft) ship in the atlas but are not in the sprite preview grid.
    frames = {n: f for n, f in frames.items()
              if not n.startswith("bg_")
              and max(f["sourceSize"]["w"], f["sourceSize"]["h"]) <= 64}
    assert "fx_light_shaft" not in frames, "light shaft must be filtered from the grid"
    max_side = max(max(f["sourceSize"]["w"], f["sourceSize"]["h"]) for f in frames.values())
    cell = max_side * SCALE + 8
    assert preview.width == COLS * cell, (
        f"preview width {preview.width} != {COLS * cell}: cells are not sized to the largest sprite "
        "(old 64px cells squeeze 32px characters to 2x)"
    )
    names = sorted(frames)
    checked = 0
    for i, name in enumerate(names):
        src = Image.open(f"{folder}/pack/singles/{name}.png").convert("RGBA")
        w, h = src.size
        cx, cy = (i % COLS) * cell, (i // COLS) * cell
        # sprite is centred horizontally, bottom-aligned inside the cell
        ox = cx + 4 + (cell - 8 - w * SCALE) // 2
        oy = cy + 4 + (cell - 8 - h * SCALE)
        # sample the middle pixel of an opaque source pixel; it must match at 4x
        for y in range(h):
            for x in range(w):
                r, g, b, a = src.getpixel((x, y))
                if a == 255:
                    got = preview.getpixel((ox + x * SCALE + SCALE // 2, oy + y * SCALE + SCALE // 2))
                    assert got == (r, g, b), (
                        f"{name}: preview pixel {got} != source {(r, g, b)} at 4x; "
                        "sprite was resized to a fixed box instead of scaled by its own size"
                    )
                    checked += 1
                    break
            else:
                continue
            break
    assert checked >= len(names) // 2, "too few sprites verified"
    print(f"PREVIEW TEST OK: {len(names)} sprites at true {SCALE}x scale, cell {cell}px")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python3 python/test_preview.py <out/ruins folder>")
    main(sys.argv[1])
