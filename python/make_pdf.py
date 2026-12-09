"""Build the Mossbound Ruins hero pack PDF from the NEW Blender renders.
Every image embedded is a render made in this build (bpy, Cycles CPU).
Run: python3 python/make_pdf.py out-blender
Reads <dir>/raw/*.png + <dir>/sheets.json (made by blender/hero.py and
python/sprite_sheets.py); writes <dir>/mossbound-hero-pack.pdf.
The PDF is a build artifact only: it is never committed.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from PIL import Image
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import (SimpleDocTemplate, Paragraph, Spacer, Image as
                                RImage, PageBreak, Table, TableStyle)

OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "out-blender")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TMP = tempfile.mkdtemp(prefix="heropdf_")
META = json.load(open(os.path.join(OUT, "sheets.json")))
st = getSampleStyleSheet()


def qa(cmd, env=None):
    """Run a QA script on THESE renders; any failure stops the PDF build."""
    e = dict(os.environ)
    e.update(env or {})
    subprocess.run([sys.executable, *cmd], cwd=ROOT, env=e, check=True)


# The PDF claims the checks passed for these exact renders, so run them HERE
# (not only in another workflow): cheap checks first, then the blink control
# render (same pose, open eyes) and the full sheet QA that compares them.
qa(["python/test_hero64.py", OUT])
qa(["python/test_hero_stride.py"], {"HERO_OUT": OUT})
qa(["blender/hero.py", OUT + "-open"], {"QA_NO_BLINK": "1"})
shutil.copy(os.path.join(OUT + "-open", "raw", "idle_04.png"),
            os.path.join(OUT, "raw", "idle_04_open.png"))
qa(["python/test_blender_sheets.py", OUT])


def on_checker(path, out):
    im = Image.open(path).convert("RGBA")
    bg = Image.new("RGB", im.size, "#2A2A30")
    px = bg.load()
    s = 16
    for y in range(im.height):
        for x in range(im.width):
            if (x // s + y // s) % 2:
                px[x, y] = (58, 58, 66)
    bg.paste(im, (0, 0), im)
    bg.save(out)
    return bg.size


def img(path, maxw, maxh):
    w, h = Image.open(path).size
    k = min(maxw / w, maxh / h)
    return RImage(path, w * k, h * k)


def footer(c, d):
    c.setFont("Helvetica", 8)
    c.setFillColor(colors.HexColor("#666666"))
    c.drawString(40, 24, "Mossbound Ruins hero pack - original Blender renders")
    c.drawRightString(d.pagesize[0] - 40, 24, f"page {d.page}")


story = []
P = lambda t, s="BodyText": story.append(Paragraph(t, st[s]))
G = lambda h=10: story.append(Spacer(1, h))

# --- cover -----------------------------------------------------------------
P("Mossbound Ruins", "Title")
P("Hero pack: the lantern keeper (original character)", "Heading2")
G()
P("Every picture in this PDF is NEW: rendered in this build with Blender "
  "(bpy, Cycles on CPU), then downscaled to pixel art with a fixed "
  "24-colour palette. Nothing is copied from any existing game.")
G()
P("Contents", "Heading3")
for line in ["2. Large preview: idle (6 frames) and run (8 frames), x6 zoom",
             "3. Sprite sheets, 96 px tall (QA master)",
             "4. Sprite sheets, 64 px tall (the game size)",
             "5. Every idle frame, full render size",
             "6. Every run frame, full render size",
             "7. Palette and build specs"]:
    P(line)
story.append(PageBreak())

# --- preview ---------------------------------------------------------------
P("Large preview (x6, nearest-neighbour)", "Heading2")
P("Top row: idle, 6 frames at 8 fps. Bottom row: run, 8 frames at 12 fps. "
  "Checkerboard = transparent background.")
G()
story.append(img(os.path.join(OUT, "preview_hero.png"), 515, 620))
story.append(PageBreak())

# --- sheets ----------------------------------------------------------------
for page_h, title, key, suf in ((96, "Sprite sheets - 96 px (QA master)",
                                 "animations", ""),
                                (64, "Sprite sheets - 64 px (game size)",
                                 "animations_64", "_64")):
    P(title, "Heading2")
    for name in ("idle", "run"):
        a = META[key][name]
        P(f"<b>{name}</b>: {a['frames']} frames, cell {a['frame_w']} x "
          f"{a['frame_h']} px, {a['fps']} fps, loops. File: {a['file']}")
        p = os.path.join(TMP, f"sheet_{name}{suf}.png")
        on_checker(os.path.join(OUT, a["file"]), p)
        story.append(img(p, 515, 300))
        G()
    story.append(PageBreak())

# --- every raw frame -------------------------------------------------------
for anim, n, cols in (("idle", 6, 3), ("run", 8, 4)):
    P(f"Every {anim} frame (512 px renders, transparent)", "Heading2")
    cells = []
    for i in range(n):
        p = os.path.join(TMP, f"frame_{anim}_{i}.png")
        on_checker(os.path.join(OUT, "raw", f"{anim}_{i:02d}.png"), p)
        cells.append([img(p, 120, 120), ])
    rows = [cells[i:i + cols] for i in range(0, n, cols)]
    t = Table(rows)
    t.setStyle(TableStyle([("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
                           ("ALIGN", (0, 0), (-1, -1), "CENTER")]))
    story.append(t)
    G()
    if anim == "idle":
        P("Frame 5 (index 4) is the blink: dark lid bars replace the white "
          "eye dots for one frame.")
    else:
        P("Long strides with the rear shin kicked up; the lowest boot rests "
          "on the ground line in every frame (verified by an independent "
          "geometry check).")
    story.append(PageBreak())

# --- palette + specs -------------------------------------------------------
P("Fixed palette (24 colours)", "Heading2")
sw = []
for h in META["palette"]:
    sw.append(Table([[""]], colWidths=44, rowHeights=26,
                    style=TableStyle([("BACKGROUND", (0, 0), (0, 0),
                                       colors.HexColor(h)),
                                      ("BOX", (0, 0), (0, 0), 0.5,
                                       colors.grey)])))
rows = [[sw[i] for i in range(r, min(r + 6, len(sw)))]
        for r in range(0, len(sw), 6)]
story.append(Table(rows))
G()
P(f"Colours actually used by the hero: {META['colours_used']} of 24.")
G(14)
P("Build specs", "Heading2")
for line in ["Engine: Blender Cycles, CPU, 24 samples, transparent film",
             "Look: two-tone cel materials + Freestyle dark outline (#221A17)",
             "Camera: orthographic side view",
             "Rig: 12-bone skeleton (root, spine, head, cloak, 2 thighs, "
             "2 shins, 2 arms, staff, lantern) - every frame is a real pose",
             "Raw frames 512 px; sheets 96 px and 64 px tall, one shared "
             "trim box so scale and ground line match across animations",
             "Lantern glow: dithered pixel rings drawn only on empty pixels",
             "All checks ran on THESE renders inside this build and passed "
             "(palette count, frame counts, transparency, blink, stride); "
             "the PDF only builds if every check passes"]:
    P("- " + line)

PDF = os.path.join(OUT, "mossbound-hero-pack.pdf")
doc = SimpleDocTemplate(PDF, pagesize=A4, topMargin=44, bottomMargin=44)
doc.build(story, onFirstPage=footer, onLaterPages=footer)
print("saved", PDF + ":", doc.page, "pages,", os.path.getsize(PDF), "bytes")
