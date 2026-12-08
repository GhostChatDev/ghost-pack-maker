#!/usr/bin/env python3
"""Makes the 3 store listing images for Mossbound Ruins from the real pack files.
Run: python3 python/make_listing.py <build folder> <output folder>
Needs: pip install pillow
Outputs: listing_cover.png (1280x720), listing_contents.png, listing_animations.png.
No new art is drawn here: every sprite comes from the built pack.
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

BG = "#12353b"
SAND = "#f4efe4"
TEAL = "#1d6f6a"


def font(size: int, bold: bool = False):
    name = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    # No matplotlib needed: try the system font paths, then matplotlib's copy
    # if it happens to be installed, then Pillow's built-in font.
    candidates = [
        "/usr/share/fonts/truetype/dejavu/" + name,
        "/usr/share/fonts/dejavu/" + name,
        "/usr/share/fonts/TTF/" + name,
    ]
    try:
        import matplotlib
        candidates.append(matplotlib.get_data_path() + "/fonts/ttf/" + name)
    except ImportError:
        pass
    for p in candidates:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default(size)


def sprite(singles: Path, name: str, zoom: int) -> Image.Image:
    im = Image.open(singles / (name + ".png")).convert("RGBA")
    return im.resize((im.width * zoom, im.height * zoom), Image.NEAREST)


def cover(b: Path, out: Path) -> None:
    pack = b / "pack"
    layers = json.loads((pack / "layers.json").read_text())
    anims = json.loads((pack / "animations.json").read_text())
    singles = pack / "singles"
    im = Image.new("RGB", (1280, 720), BG)
    # real background layers, scaled exactly 2x to fill 1280x720, far to near
    order = [n for n in sorted(layers) if n.startswith("bg_court") and not n.endswith("_fore")]
    for n in order:
        l = Image.open(pack / layers[n]["file"]).convert("RGBA")
        l = l.resize((l.width * 2, l.height * 2), Image.NEAREST)
        im.paste(l, (0, 0), l)
    # real ground row along the bottom
    for i, x in enumerate(range(0, 1280, 96)):
        piece = "ground_left" if i == 0 else "ground_middle"
        im.paste(sprite(singles, piece, 6), (x, 624), sprite(singles, piece, 6))
    # real hero (run frame) and enemies standing on the ground
    hero = sprite(singles, anims["wanderer_run"]["frames"][2], 6)
    im.paste(hero, (200, 624 + 12 - hero.height), hero)
    ex = 760
    for g in ["enemy_sentry_run", "enemy_wisp_idle", "enemy_bruiser_run"]:
        if g in anims:
            e = sprite(singles, anims[g]["frames"][0], 5)
            im.paste(e, (ex, 624 + 12 - e.height), e)
            ex += 150
    # title band on top, drawn text (store listing, not in-game art)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 1280, 120), fill=BG)
    d.text((40, 22), "MOSSBOUND RUINS", font=font(52, True), fill=SAND)
    frames = json.loads((pack / "atlas.json").read_text())["frames"]
    d.text((42, 84), f"2D platformer asset pack  |  {len(frames)} sprites + {len(layers)} parallax layers  |  original art",
           font=font(22), fill="#90c9c0")
    im.save(out / "listing_cover.png")


def sheet(b: Path, out: Path, title: str, names: list, cols: int, cell: int, zoom: int, fname: str) -> None:
    singles = b / "pack" / "singles"
    rows = (len(names) + cols - 1) // cols
    head = 90
    im = Image.new("RGB", (cols * cell, head + rows * cell), SAND)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, im.width, head), fill=BG)
    d.text((30, 24), title, font=font(34, True), fill=SAND)
    for i, n in enumerate(names):
        p = singles / (n + ".png")
        if not p.exists():
            continue
        raw = Image.open(p).convert("RGBA")
        # fit inside the cell so tall pieces (banner, vines, islands) never
        # spill into the header or the neighbouring rows
        fit = max(1, min(zoom, (cell - 12) // max(raw.width, raw.height)))
        s = raw.resize((raw.width * fit, raw.height * fit), Image.NEAREST)
        x = (i % cols) * cell + (cell - s.width) // 2
        y = head + (i // cols) * cell + (cell - s.height) - 6
        im.paste(s, (x, y), s)
    im.save(out / fname)


def main(build: str, out_dir: str) -> None:
    b = Path(build)
    out = Path(out_dir)
    out.mkdir(parents=True, exist_ok=True)
    frames = json.loads((b / "pack" / "atlas.json").read_text())["frames"]
    anims = json.loads((b / "pack" / "animations.json").read_text())
    cover(b, out)
    terrain = [n for n in sorted(frames) if n.startswith(("ground_", "platform_", "tile_", "world_", "decor_"))
               and not n.startswith(("twilight_", "sunlit_"))]
    sheet(b, out, f"TERRAIN & DECORATIONS  ({len(terrain)} pieces)", terrain, 10, 108, 5, "listing_contents.png")
    anim_names = []
    for a in sorted(anims):
        anim_names.extend(anims[a]["frames"][:4])
    sheet(b, out, f"ANIMATIONS  ({len(anims)} clips, first 4 frames each)", anim_names, 12, 108, 3, "listing_animations.png")
    print("Listing images saved to", out_dir)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: python3 python/make_listing.py <build folder> <output folder>")
    main(sys.argv[1], sys.argv[2])
