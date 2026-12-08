# Phase 3: World — ready-to-run brief for Ghost Code

Paste everything below "START" as the next task message. Budget needed: about $1–2.
Goal: terrain completeness (slopes, corners, floating platforms), decorations, 2 new biomes.
All art is drawn by our own code in the Mossbound Ruins style. Original only, never copied.

## START

Build Phase 3 World for the Mossbound Ruins pack in this repo. Keep the existing pipeline:
godot/tools/ruins_art.gd draws art, godot/tools/build_pack.gd packs + QA, verify_pack.gd
checks the zip, python tests check the pack files, .github/workflows/pack.yml runs them.
Do not rename anything. Work one file per step, commit every 2–3 files, then check_ci.

### Step 1 — godot/tools/world_art.gd (new file)
Static funcs that return Image, same palette as ruins_art.gd, seeded RNG (seed 7) so
builds are pixel-identical. Draw at 16px grid like the existing tiles.

Terrain set (each 16x16 unless noted), mossy stone like the current tiles:
- slope_left, slope_right (45° grass-capped ramp)
- corner_inner_tl, corner_inner_tr, corner_inner_bl, corner_inner_br
- corner_outer_tl, corner_outer_tr (rounded grass edge)
- cap_left, cap_right, cap_single (end pieces)
- pillar_top, pillar_mid, pillar_base (16x16 stackable column)
- platform_thin (16x8 grass ledge, one-way)
- arch (32x32 stone archway with a hole, like an aqueduct piece)
Floating islands (like the reference sheet of chunky stone islands):
- island_small (32x32, moss top, orange dirt band, tapered rocky bottom)
- island_wide (64x32, same treatment, one boulder on top)
- island_point (32x48, tall pointed bottom)

Decorations (transparent backgrounds, small):
- bush, fern, grass_tuft, mushroom_pair, dead_branch, banner_red (16x32),
  pot_plant, ivy_strip (16x32), lantern_post (16x32, unlit)

### Step 2 — biomes (in world_art.gd or a small biome helper)
Recolor the same terrain shapes with two new palettes, no new shapes needed:
- biome_twilight: stone #3A4A5A → #2A2350 range, moss → #6A4FA0, sky accents #3A6FB0
- biome_sunlit: stone → #A89888 sandstone, moss → #8AB040, dirt → #D08040
Ship each recolored set under names twilight_* and sunlit_* in atlas.json.
Write the palettes into a palettes.json in the pack so buyers can recolor too.

### Step 3 — build_pack.gd wiring
Add the new images to the pack list and atlas.json with correct rects. Add normal maps
only for solid terrain tiles (reuse the existing normal-map generator). Extend QA so
every new tile is non-empty and every atlas rect matches its image size. Update the
pack README.txt tile list and counts. Rebuild out-ruins JSON snapshots.

### Step 4 — python/test_world.py (new test) + workflow
Checks: all named tiles exist in atlas.json; slopes/corners are 16x16; arch 32x32;
islands have the stated sizes and transparent corners; both biome sets have the same
tile names as the base set; palettes.json has both biomes; decorations have alpha.
Add one step to .github/workflows/pack.yml (new step only, never edit existing steps):
python3 python/test_world.py out-ruins/pack

### Step 5 — game slice + verify
Draw one slope and one floating island in godot/game/main.gd behind the play area as
proof the pieces line up on the 16px grid (visual only, no collision yet — say so).
Run in sandbox: build, verify zip, test_world.py, headless scene load. Then check_ci.

### Done means
Slopes, corners, caps, pillars, arch and 3 floating islands exist in the zip;
9 decorations exist; twilight and sunlit biome sets exist with palettes.json;
QA + zip verify + test_world pass; CI green; README lists the new counts honestly.

Honesty rules: no copied art, names or shapes from any existing game; label everything
code-made; report real check counts only; say plainly what was not viewed or played.
