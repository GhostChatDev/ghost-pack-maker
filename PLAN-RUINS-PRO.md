# Ruins Pro: everything to add, and the plan

Goal: make our Ruins pack look and MOVE like a Dead Cells-quality game.
Reference: the Dead Cells gameplay video Paul sent (youtube.com/watch?v=fpCX5TzsGQU) and the 4 art photos.
Rule that never changes: original art only. We copy the TECHNIQUES (how it moves, lights and layers),
never their characters, names, sprites or levels. Our pack stays "Ruins" with our own wanderer, enemies and palette.

## What we already ship (checked in out-ruins/pack/animations.json)

- Hero "wanderer": idle 4f, run 6f, attack 4f, jump 1f, fall 1f, hurt 1f.
- 3 enemies (bruiser, sentry, wisp): idle 4f, run 4f, attack 4f, hurt 1f each.
- Terrain tiles + decorations (pillars, ferns, crystals, flowers...), one atlas, QA checks, zip verify, PDF guide.

That is a starter. The gap to the video is mostly ANIMATION COUNT, LIGHT, and LAYERS.

## The full list of additions

### A. Hero animation set (the biggest visible gap)
1. Jump split into 3 parts: launch (2f), rise loop (2f), apex hang (1f) - the floaty top is the signature feel.
2. Fall loop (2f) with cloth/hair trailing up.
3. Land (3f) with squash + dust puff.
4. Roll/dodge (6f) with 2 afterimage frames - the core movement of the reference.
5. Attack combo: 3 chained swings (4f each) instead of one attack.
6. Heavy/charged attack (6f) with wind-up hold.
7. Air attack / down-slam (4f).
8. Wall slide (2f) + wall jump (2f).
9. Ledge grab + climb up (4f).
10. Hurt knockback (2f) and death (6f) with dissolve.
11. Heal/idle-break animation (6f) for personality.
12. Run start/stop transition frames (2f each) so movement never snaps.
13. Cape/scarf as a separate 4f overlay strip that follows any pose (cheap, huge feel win).

### B. Enemy animation set
14. Each enemy: spawn/teleport-in (4f), death (6f), stagger (2f), turn-around (2f).
15. Bruiser: telegraphed wind-up (3f, glows BEFORE the hit - danger warns early).
16. Sentry: shield-up/shield-break states (2f each) + projectile sprite (3f).
17. Wisp: float bob (4f), charge-up glow (3f), burst (4f).
18. One elite variant per enemy: same skeleton, recolored + 1 extra accessory, +2 attack frames.
19. One mini-boss (bigger sprite, 8f attack, 6f death) - packs with a boss sell better.

### C. Combat feel (code-drawn, shipped as Godot demo scenes + JSON recipes)
20. Hit-stop recipe: 2-4 frame freeze on every hit (data in animations.json: hitstop field).
21. Hit flash: white-flash shader (.gdshader) for any sprite.
22. Knockback + screen-shake recipe (trauma value, decays; not random jitter).
23. Slash arc VFX strip (6f) + impact spark strip (4f) + dust puff strip (4f).
24. Damage-number font strip (0-9, crit style).
25. Death dissolve shader + ember particle sprite.
26. Afterimage/ghost-trail shader for rolls and dashes.

### D. Backgrounds and depth (this is what the 4 photos show)
27. 4 parallax layers per biome, 16:9 wide: sky+far silhouette city, mid ruins, near ruins, foreground grass/branches strip.
28. 2 biomes at launch: "Sunken Ruins" (blue/purple, matches photo 1) and "Overgrown Court" (warm stone + green, photos 2-4).
29. Animated ambient strips: birds flock (4f), falling leaves (4f), floating dust motes (3f), water shimmer tile (4f).
30. Light shafts sprite (soft additive PNG) + Godot Light2D setup scene.
31. Normal-map versions of tiles (we generate them in code from the height of the pixel shading) so 2D lights actually shade the stone - this is the single biggest "not generic AI art" upgrade.

### E. Terrain completeness
32. Full autotile set (47-tile blob) per biome instead of loose tiles - buyers can paint levels in Godot's TileMap directly.
33. Slopes (2 angles), one-way platforms, ladders/vines (3f sway).
34. Hazards: spikes (idle+trigger 3f), crumbling platform (4f), swinging blade trap (6f).
35. Interactables: door (open 4f), chest (open 5f), lever (2f), checkpoint shrine (idle 4f + activate 6f), shop stall.
36. Breakables: pot/crate (break 4f) with debris sprites.

### F. Engine-ready exports (what makes it worth $39 not $9)
37. Godot 4 ready-made scenes: Hero.tscn with AnimationPlayer wired to every clip, Enemy.tscn, TileMap with the autotile TileSet, ParallaxBackground scene.
38. SpriteFrames .tres resources so clips drag-and-drop into AnimatedSprite2D.
39. Phaser atlas (already have) + Unity import guide + generic PNG-sequence folders.
40. A playable 1-screen demo (Godot web export) that shows roll, combo, hit-stop, parallax - this becomes the listing video and the itch.io embed.

### G. Packaging and proof
41. Preview sheet per category + one animated GIF of the hero combo (made from our own frames in code).
42. PDF guide updated: animation timings table, hit-stop recipes, light setup, autotile painting steps.
43. QA additions: every clip's frame sizes match; loop flags correct; every animation frame exists in atlas; normal maps same size as base tiles.

## Phases (each is one Ghost Code build task, inside a small budget)

- Phase 1 "Feel" (~$2-4): items 1-13, 20-26 + demo scene. The pack starts to MOVE like the video. Do this first.
- Phase 2 "Depth" (~$2-4): items 27-31. The pack starts to LOOK like the photos.
- Phase 3 "World" (~$2-4): items 14-19, 32-36.
- Phase 4 "Ship" (~$1-2): items 37-43, listing on itch.io + Gumroad at $39 bundle (pack + demo + guide), Part 3 "Game starter" range.

Why this order: animation feel is what people judge in the first 3 seconds of a listing GIF; backgrounds second; content volume last.

## What we will NOT do
- No copying Dead Cells sprites, names, logo, or "in the style of Motion Twin" prompts.
- No 3D-to-2D prerender pipeline (their actual technique) - too costly for us now; hand-drawn-in-code pixel art at higher frame counts gets 80% of the feel.
- No music/SFX in v1 (licensing risk); add our own code-made sounds later.

Honest limit: our sprites are drawn by code, so they are simpler than a hand-animated studio game.
The plan closes the gap with frame count, shaders and lighting, not by pretending to be their art.
