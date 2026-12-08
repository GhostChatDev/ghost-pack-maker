# Next brief: painterly graphics, our way (Phase 5 — "The Painted Ruins")

Goal: move Mossbound Ruins from chunky pixel art toward the soft hand-painted
look in the owner's two reference photos — big gnarled tree, layered misty
depth, dappled warm light — while keeping everything ORIGINAL and in our
palette. We copy the painting technique, never that game's characters, deer,
HUD or art.

Reference made this session (on the branch, view it on PR #2):
`design/reference-painterly.png` — one painted scene in our colours:
navy sky #101828/#1a2436, teal stone #3d5a80/#778da9, moss #527a58/#2a4d3e,
amber light #ffb703/#ffd166, cyan mist #8ecae6. Build every layer to match it.

## Why painted, not more pixels
The photos get their feel from 4 things, not resolution:
1. **Layered depth** — 4-5 layers, far ones darker, bluer and blurrier.
2. **One huge organic anchor** — the gnarled tree dwarfs the player.
3. **Dappled light** — warm pools on the ground, cool mist everywhere else.
4. **Soft shading** — gradients inside shapes, no hard 1-pixel outlines.
Our pack already has 1+2 (parallax layers.json, world pieces). The upgrade is
3+4 plus replacing the blocky silhouettes with painted ones.

## The way (hybrid pipeline — recommended)
Keep the pack 100% code-generated (that is its selling point: seeded,
reproducible, recolourable). Add a painterly RENDER MODE to the generators:

### Step 1 — `godot/tools/paint.gd` (new, ~150 lines)
Painterly drawing helpers on top of draw.gd:
- `soft_fill(img, rect_or_poly, base, shade, light_dir)`: fill with a 3-stop
  vertical gradient (shade -> base -> light) instead of flat colour.
- `blob(img, cx, cy, r, colors, seed)`: overlapping soft circles with jittered
  radius (seeded noise) for foliage clumps — reads as painted leaves.
- `dapple(img, band_y, seed)`: warm elliptical light pools (#ffd166 at 25%
  alpha, blurred edge by 3 alpha steps) scattered on the ground band.
- `mist(img, y, color)`: horizontal alpha bands, strongest at the horizon.
All seeded: same seed, same picture (keeps the reproducibility QA test).

### Step 2 — `godot/tools/forest_art.gd` (new)
The anchor pieces, painted:
- `world_great_tree` 96x96: gnarled trunk via 3 curved tapered strokes
  (quadratic paths), root flares, moss blobs on the north side.
- `world_canopy` 128x48: foliage strip of blobs, hangs from the top edge.
- `world_root_arch` 48x32: a curving root the player can walk under.
- `deco_firefly_glow`, `deco_grass_tuft`, `deco_fern` in soft style.

### Step 3 — repaint the 8 bg layers with paint.gd
`depth_art.gd` gets a `style` argument: "pixel" (current, unchanged) or
"painted". Painted mode: gradient sky, mist bands, blob foliage, one great
tree in the mid layer, dapple on the near layer. Ship BOTH in the zip:
`layers/pixel/` and `layers/painted/`, `layers.json` gains a `style` key.
Buyers choose; the $39 price now covers two full art styles.

### Step 4 — game slice shows the painted mode
`main.gd`: press T to toggle pixel/painted backgrounds live (one variable
swaps which depth_tex set is drawn). This is the demo video's money shot:
same game, one key, two styles.

### Step 5 — tests (new files, never edit locked ones)
- `python/test_painted.py`: painted layers exist, same sizes/factors as pixel
  ones, gradient present (top row colour != bottom row colour), dapple band
  has warm pixels, seeded rebuild is pixel-identical.
- `godot/game/test_paint_toggle.gd`: both texture sets load, toggle swaps keys.
- Add both to pack.yml next to the existing depth steps.

### Step 6 — relist
Update LISTING.md: "two art styles in one pack — crisp pixel + hand-painted",
regenerate listing_cover.png with a painted hero shot, price stays $39
(the style toggle is the upgrade that justifies it against $10-15 pixel packs).

## Ready make_image prompts (if we ever want ONE painted hero sprite)
Subject: "an original hooded wanderer in a teal cloak holding a small amber
lantern, soft hand-painted digital brushwork, side view facing right, full
body, centered, on a flat pure magenta #FF00FF background, colors teal
#4fd1c5 cloak dark #1a1e24 lantern amber #ffb703, soft rim light from upper
right, no shadow on the ground, no text, no watermark".
Use design/reference-painterly.png as the style reference. One pose per
picture; never a named game's character. Budget: 8 cents per picture,
max 12 per task — the code pipeline above needs ZERO pictures.

## Order and effort
Steps 1-3 are one session (~$2-3 of AI cost). Step 4-5 half a session.
Step 6 is minutes. Do NOT repaint the hero/enemies first — backgrounds give
90% of the look in the photos for 20% of the work.

## Honest line
We match the feel — depth, softness, warm light. The tree, ruins, wanderer
and wisps are ours. No deer, no bat-creature, no ornate HUD copied.
