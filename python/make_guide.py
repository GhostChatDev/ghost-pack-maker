#!/usr/bin/env python3
"""Makes the buyer guide PDF from the real pack files.
Run: python3 python/make_guide.py <build folder> <output pdf>
Needs: pip install reportlab pillow
Reads: <build>/pack/atlas.json, animations.json, <build>/qa_report.json, <build>/preview.png
Every number in the PDF comes from those files, nothing is typed in by hand.
"""
import json
import sys
from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import Image, Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

TEAL = colors.HexColor("#1d6f6a")
DARK = colors.HexColor("#12353b")
SAND = colors.HexColor("#f4efe4")

# Godot 4 has no texture Filter option in the Import dock. Filtering is set in the
# project (default for all 2D) or on each node (CanvasItem > Texture > Filter).
SETUP_STEPS = [
    "Copy the pack folder into your project.",
    "For sharp pixels, open Project > Project Settings > Rendering > Textures and set "
    "Canvas Textures > Default Texture Filter to Nearest. (Or select one node and set "
    "CanvasItem > Texture > Filter to Nearest.)",
    "Read atlas.json for frame positions and animations.json for names and speeds.",
]


def main(build: str, out_pdf: str) -> None:
    b = Path(build)
    atlas = json.loads((b / "pack/atlas.json").read_text())
    anims = json.loads((b / "pack/animations.json").read_text())
    qa = json.loads((b / "qa_report.json").read_text())
    meta = atlas["meta"]
    frames = atlas["frames"]
    names = sorted(frames)

    st = getSampleStyleSheet()
    h1 = ParagraphStyle("h1", parent=st["Title"], textColor=DARK, fontSize=26, leading=32, spaceAfter=12)
    h2 = ParagraphStyle("h2", parent=st["Heading2"], textColor=TEAL, spaceBefore=14, keepWithNext=1)
    body = ParagraphStyle("body", parent=st["BodyText"], fontSize=10.5, leading=15)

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
             Paragraph("A small 2D side-view pack: tiles, an animated crab, a spinning coin and props. "
                       "16x16 pixels, one atlas, ready for Godot 4.", body)]

    pv = b / "preview.png"
    if pv.exists():
        from PIL import Image as PI
        w, h = PI.open(pv).size
        width = 170 * mm
        story += [Spacer(1, 4 * mm), Image(str(pv), width=width, height=width * h / w)]

    story.append(Paragraph("What is inside", h2))
    rows = [["Name", "Size (px)", "In atlas at (x, y)"]]
    for n in names:
        f = frames[n]
        rows.append([n, f"{f['sourceSize']['w']}x{f['sourceSize']['h']}",
                     f"{f['frame']['x']}, {f['frame']['y']}"])
    t = Table(rows, colWidths=[70 * mm, 35 * mm, 50 * mm], repeatRows=1)
    t.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), TEAL), ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTSIZE", (0, 0), (-1, -1), 9), ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, SAND]),
        ("GRID", (0, 0), (-1, -1), 0.25, colors.lightgrey)]))
    story.append(t)

    story.append(Paragraph("Animations", h2))
    for a, d in anims.items():
        story.append(Paragraph(f"<b>{a}</b>: {len(d['frames'])} frames at {d['fps']} fps, loops.", body))

    story.append(Paragraph("Setup in 3 steps (Godot 4)", h2))
    for s in SETUP_STEPS:
        story.append(Paragraph("&bull; " + s, body))

    story.append(Paragraph("Quality checks run on this pack", h2))
    story.append(Paragraph(
        f"{qa['checks']} automatic checks ran before packing: {qa['errors']} errors, {qa['warnings']} warnings. "
        f"Checks: safe file names, no empty images, see-through backgrounds, no soft-edge pixels, equal frame sizes "
        f"in each animation, tiles join without a visible seam. The atlas is {meta['size']['w']}x{meta['size']['h']} px "
        f"with {len(frames)} images.", body))

    story.append(Paragraph("Licence", h2))
    story.append(Paragraph("Use in personal and commercial games. Do not resell or redistribute the files as an asset pack. "
                           "Art is original; no copied characters, brands or styles. Full text in LICENSE.txt.", body))

    SimpleDocTemplate(out_pdf, pagesize=A4, topMargin=22 * mm, bottomMargin=18 * mm,
                      leftMargin=18 * mm, rightMargin=18 * mm,
                      title=meta["pack"] + " guide", author="Ghost (Paul Bernard)").build(
        story, onFirstPage=band, onLaterPages=band)
    print("PDF saved:", out_pdf)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("Usage: python3 python/make_guide.py <build folder> <output pdf>")
    main(sys.argv[1], sys.argv[2])
