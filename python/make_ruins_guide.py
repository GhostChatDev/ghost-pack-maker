#!/usr/bin/env python3
"""Makes the Mossbound Ruins buyer guide PDF with the real pack images.
Run: python3 python/make_ruins_guide.py <build folder> <output pdf>
Needs: pip install reportlab pillow
Reads: <build>/pack/{atlas.json,animations.json,layers.json,palettes.json},
       <build>/qa_report.json, <build>/preview.png and the PNGs themselves.
Every number in the PDF comes from those files, nothing is typed in by hand.
"""
import json
import sys
from pathlib import Path

from PIL import Image as PI
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import Image, Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

TEAL = colors.HexColor("#1d6f6a")
DARK = colors.HexColor("#12353b")
SAND = colors.HexColor("#f4efe4")
SETUP_STEPS = [
    "Copy the pack folder into your project.",
    "For sharp pixels, open Project > Project Settings > Rendering > Textures and set "
    "Canvas Textures > Default Texture Filter to Nearest. (Or select one node and set "
    "CanvasItem > Texture > Filter to Nearest.)",
    "Read atlas.json for frame positions, animations.json for names and speeds, and "
    "layers.json for background scroll factors. Add collisions and gameplay yourself.",
]


def scaled(path: Path, width_mm: float) -> Image:
    w, h = PI.open(path).size
    width = width_mm * mm
    return Image(str(path), width=width, height=width * h / w)


def strip(sheet: Path, names, cols: int, cell: int, zoom: int, bg="#f4efe4") -> Image:
    """Compose a labelled-free strip of real PNGs on a flat background."""
    rows = (len(names) + cols - 1) // cols
    im = PI.new("RGB", (cols * cell * zoom, rows * cell * zoom), bg)
    for i, n in enumerate(names):
        p = sheet / (n + ".png")
        if not p.exists():
            continue
        s = PI.open(p).convert("RGBA")
        s = s.resize((s.width * zoom, s.height * zoom), PI.NEAREST)
        x = (i % cols) * cell * zoom + (cell * zoom - s.width) // 2
        y = (i // cols) * cell * zoom + (cell * zoom - s.height)
        im.paste(s, (x, y), s)
    return im


def main(build: str, out_pdf: str) -> None:
    b = Path(build)
    pack = b / "pack"
    atlas = json.loads((pack / "atlas.json").read_text())
    anims = json.loads((pack / "animations.json").read_text())
    layers = json.loads((pack / "layers.json").read_text())
    qa = json.loads((b / "qa_report.json").read_text())
    meta = atlas["meta"]
    frames = atlas["frames"]
    singles = pack / "singles"
    tmp = b / "guide_art"
    tmp.mkdir(exist_ok=True)

    st = getSampleStyleSheet()
    h1 = ParagraphStyle("h1", parent=st["Title"], textColor=DARK, fontSize=26, leading=32, spaceAfter=12)
    h2 = ParagraphStyle("h2", parent=st["Heading2"], textColor=TEAL, spaceBefore=14, keepWithNext=1)
    body = ParagraphStyle("body", parent=st["BodyText"], fontSize=10.5, leading=15)
    cap = ParagraphStyle("cap", parent=body, fontSize=9, textColor=colors.HexColor("#4a6468"))

    def band(c, d):
        c.saveState()
        c.setFillColor(DARK)
        c.rect(0, A4[1] - 14 * mm, A4[0], 14 * mm, fill=1, stroke=0)
        c.setFillColor(colors.white)
        c.setFont("Helvetica-Bold", 10)
        c.drawString(18 * mm, A4[1] - 9 * mm, f"{meta['pack']}  v{meta['version']}")
        c.setFillColor(colors.grey)
        c.setFont("Helvetica", 8)
        c.drawString(18 * mm, 10 * mm, "Made by Ghost (Paul Bernard) with Ghost Code. Original art, drawn by code.")
        c.restoreState()

    story = [Spacer(1, 8 * mm), Paragraph(meta["pack"] + " Asset Pack", h1),
             Paragraph(f"{len(frames)} atlas sprites plus {len(layers)} wide background layers. "
                       "Terrain with slopes, corners, caps, pillars, an arch and floating islands, "
                       "decorations, two biome palettes, a full wanderer animation set and three "
                       "original enemies. Every image below is a real file from this build.", body)]

    # --- backgrounds: real layer PNGs, one per row ---
    story.append(Paragraph("Background layers (real files from layers/)", h2))
    for n in sorted(layers):
        p = pack / layers[n]["file"]
        if p.exists():
            story.append(scaled(p, 170))
            story.append(Paragraph(f"{n} — scroll factor {layers[n]['parallax']}", cap))
            story.append(Spacer(1, 2 * mm))

    # --- terrain and decorations, composed from the real singles ---
    groups = {
        "Terrain": [n for n in sorted(frames) if n.startswith(("ground_", "platform_", "tile_", "world_"))
                    and not n.startswith(("twilight_", "sunlit_"))],
        "Decorations": [n for n in sorted(frames) if n.startswith("decor_")],
    }
    for title, names in groups.items():
        story.append(Paragraph(title + " (real singles/ files)", h2))
        for i in range(0, len(names), 12):
            chunk = names[i:i + 12]
            p = tmp / (title.lower() + str(i) + ".png")
            strip(singles, chunk, 6, 34, 3).save(p)
            story.append(scaled(p, 170))

    # --- character animation strips: first 6 frames of each wanderer anim ---
    story.append(Paragraph("The wanderer (first frames of each animation)", h2))
    wander = [a for a in anims if a.startswith("wanderer_")]
    for a in wander:
        p = tmp / (a + ".png")
        strip(singles, anims[a]["frames"][:6], 6, 34, 3).save(p)
        story.append(scaled(p, 170))
        story.append(Paragraph(f"{a}: {len(anims[a]['frames'])} frames at {anims[a]['fps']} fps, "
                               + ("loops" if anims[a]["loop"] else "plays once"), cap))

    # --- enemies ---
    story.append(Paragraph("Enemies (first frames of each animation)", h2))
    for a in [x for x in anims if x.startswith("enemy_")]:
        p = tmp / (a + ".png")
        strip(singles, anims[a]["frames"][:6], 6, 34, 3).save(p)
        story.append(scaled(p, 170))
        story.append(Paragraph(f"{a}: {len(anims[a]['frames'])} frames at {anims[a]['fps']} fps, "
                               + ("loops" if anims[a]["loop"] else "plays once"), cap))

    # --- second style: the painted set, real files from layers/painted/ ---
    painted_path = pack / "painted.json"
    if painted_path.exists():
        painted = json.loads(painted_path.read_text())
        story.append(Paragraph("Second style: The Painted Ruins (real files from layers/painted/)", h2))
        story.append(Paragraph(
            f"{len(painted)} soft hand-painted-style images ship beside the pixel art: "
            "parallax scenes with the same sizes and scroll factors, plus tree, bush, root and "
            "glow pieces. Mix styles or pick one. The playable demo switches styles with the T key.", body))
        for n in sorted(painted):
            p = pack / painted[n]["file"]
            if p.exists():
                # tall pieces (the big tree) get a height cap so they fit the page
                w_px, h_px = PI.open(p).size
                width_mm = min(170.0, 150.0 * w_px / h_px)
                story.append(scaled(p, width_mm))
                fac = painted[n]["parallax"]
                desc = f"scroll factor {fac}" if fac is not None else "scene piece, place by hand"
                story.append(Paragraph(f"{n} — {painted[n]['width']}x{painted[n]['height']} px, {desc}", cap))
                story.append(Spacer(1, 2 * mm))

    story.append(Paragraph("Setup in 3 steps (Godot 4)", h2))
    for s in SETUP_STEPS:
        story.append(Paragraph("&bull; " + s, body))

    # --- Unity: the importer that really ships inside the zip ---
    unity_dir = pack / "unity"
    if (unity_dir / "Editor" / "MossboundImporter.cs").exists():
        story.append(Paragraph("Unity (import script included)", h2))
        story.append(Paragraph(
            "The zip includes unity/Editor/MossboundImporter.cs. Copy the unity folder into "
            "Assets/, copy atlas.png, atlas.json and animations.json into Assets/MossboundRuins/, "
            "then run Tools &gt; Mossbound Ruins &gt; Import pack. It slices the atlas with point "
            "filtering and bottom-centre pivots and builds one AnimationClip per animation. "
            "Honest note: the script has not been run inside a Unity editor by us; if your Unity "
            "version rejects it, drag the PNGs from singles/ in and set Filter Mode to Point.", body))

    story.append(Paragraph("Quality checks run on this pack", h2))
    story.append(Paragraph(
        f"{qa['checks']} automatic checks ran before packing: {qa['errors']} errors, {qa['warnings']} warnings. "
        f"Checks: safe file names, no empty images, see-through backgrounds, no soft-edge pixels, equal frame "
        f"sizes in each animation, tiles join without a visible seam. The atlas is "
        f"{meta['size']['w']}x{meta['size']['h']} px with {len(frames)} images.", body))

    story.append(Paragraph("Licence", h2))
    story.append(Paragraph("Use in personal and commercial games. Do not resell or redistribute the files as an "
                           "asset pack. Art is original; no copied characters, brands or styles. Full text in "
                           "LICENSE.txt.", body))

    SimpleDocTemplate(out_pdf, pagesize=A4, topMargin=22 * mm, bottomMargin=18 * mm,
                      leftMargin=18 * mm, rightMargin=18 * mm,
                      title=meta["pack"] + " guide", author="Ghost (Paul Bernard)").build(
        story, onFirstPage=band, onLaterPages=band)
    print("PDF saved:", out_pdf)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: python3 python/make_ruins_guide.py <build folder> <output pdf>")
    main(sys.argv[1], sys.argv[2])
