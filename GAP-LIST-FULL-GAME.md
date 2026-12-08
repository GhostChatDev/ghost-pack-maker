# Gap list: from asset pack to a full action-platformer game

Honest line first: we match Dead Cells' **feel and systems** (fast movement,
combo combat, roll i-frames, room-based runs, meta progression). We never copy
its art, characters, names or levels. Our world is Mossbound Ruins, our hero is
the wanderer, our story is The Lantern Debt. All original.

What we already have (built, CI green on PR #1):
- 268-image pack: terrain, slopes, corners, arch, floating islands, decorations,
  2 biome palettes, 8 parallax layers, ambient strips, tile normal maps.
- Full hero animation set: run, jump launch/rise/apex, fall, land, roll, 3-hit
  combo, heavy, air slam, wall slide/jump, ledge climb, knockback, death, heal.
- 3 enemies with idle/run/attack/hurt/death frames.
- Feel rules: hit-stop, trauma shake, particle pool, damage digits (test_feel).
- Slice rules: lantern light, wisp aggro, Wisp Mother, difficulty.json, saves.
- 4 code-made sounds, F12 screenshots, input map, window scaling.

## A. Movement and physics (the slice is a flat walk today)
1. Real controller: gravity, jump velocity, variable jump height, coyote time,
   jump buffering. CharacterBody2D + move_and_slide.
2. Collision built from the atlas: Godot TileSet with physics layers; slopes
   walkable (floor_snap + floor_max_angle), one-way platforms.
3. Wire the existing frames to real moves: roll (i-frames already in rules),
   wall slide/jump, ledge climb, air slam.
4. Drop-through platforms, vines/ladders.
5. Camera2D: follow, look-ahead, deadzone, room lock, smooth limits. Today the
   camera is fixed at 640x360.

## B. Combat (frames exist, the fighting does not)
6. Hitbox/hurtbox per frame + a combat.json with active frames, damage,
   knockback, cancel windows. This is the heart of the feel.
7. Combo chain input timing: attack1 -> attack2 -> attack3, heavy, air slam.
8. Stagger and hit reactions on enemies; hit-stop applied to both sides.
9. Parry/shield and a ranged weapon (bow or throw) as second weapon class.
10. Enemy AI: patrol, telegraph wind-up, chase, attack cooldown, leash, groups.
11. Enemy death -> loot drop (currency, food, weapon).
12. Status effects: bleed, poison, freeze + small icons over heads.
13. Boss with phases and telegraphed patterns (Wisp Mother is one HP gate today),
    arena lock, boss health bar UI.

## C. World and run structure (the roguelite loop)
14. Room templates (hand-made scenes on the 16px grid) + seeded random assembly
    into a level. Dead Cells' signature is procedural rooms, not noise terrain.
15. Run loop: start biome -> exits branch to 2 next biomes -> boss -> repeat.
16. Secrets, timed doors, challenge rooms.
17. Shops, treasure chests, stat scrolls between rooms.
18. Hazards: spikes, water, crumbling platforms.
19. More biomes: old town, overgrown chapel, medieval street (your photos 1 and
    2). Twilight and sunlit palettes already ship; each new biome needs its
    parallax set + room templates.

## D. Progression and economy
20. Currency ("motes") drops + a permanent unlock tree between runs.
21. Weapon pool JSON: rarity, affixes, scaling.
22. Mutation/perk choice between biomes (pick 1 of 3).
23. Two saves: run save (resume) + meta save (unlocks). Slice saves zone/HP only.
24. Difficulty tiers after first clear (our difficulty.json is the seed of this).

## E. Graphics and style polish
25. Dynamic 2D lights per biome using the tile normal maps (they ship already).
26. Weather per biome: rain, fog, embers; light shafts exist.
27. Water reflection strip + foreground occluders.
28. Shaders: enemy hit-flash, death dissolve, lantern glow falloff.
29. UI skin: pixel font, HP flasks, weapon slots, currency counter, minimap.
30. Screens: title, pause, death recap, biome intro card, unlock tree.

## F. Audio
31. Music: one loop per biome. Code-made (like audio.gd) or commissioned;
    decide before building so the style is consistent.
32. Full SFX set: footsteps per surface, jump/land/roll, each weapon, enemy
    sounds, UI clicks, ambience per biome. We have 4 sounds today.
33. Audio buses: master/music/SFX + music ducking on boss.

## G. Settings and accessibility
34. Options menu: volume sliders, fullscreen/resolution, vsync.
35. Feel sliders: shake, hit-stop, flash intensity, each can go to zero
    (photosensitivity).
36. Key remapping + gamepad buttons on the existing input map actions.
37. Telegraphs readable without colour (shape + motion, not colour alone).
38. Assist mode: damage taken %, enemy HP %, extra lives.
39. Text scale + localization scaffold (English first).

## H. Ship (Phase 4 overlap)
40. Web export demo on itch.io (free, playable in browser) — this sells the pack.
41. Godot demo scene + Unity import guide (already Phase 4).
42. Listing images and GIFs from F12 shots + Ghost Media.
43. 30-second trailer with Ghost Director (hook: the lantern mechanic).
44. Pricing: pack $39 (Part 3). The full game is a separate product later;
    do not bundle a half-finished game into the pack.

## Build order (each step ships with tests, like Phases 1-3)
- Step A: items 1, 2, 5 — controller, collision, camera. Everything waits on this.
- Step B: items 6, 7, 8 — combat data + combo + reactions.
- Step C: items 10, 11, 13 — enemy AI + boss phases.
- Step D: items 14, 15 — rooms + run loop.
- Step E: items 20, 21, 23 — currency, weapons, saves.
- Step F: items 25, 29, 30, 31, 32 — lights, UI, screens, audio.
- Step G: items 34-38 — settings.
- Step H: items 40-44 — ship.

Reality check: this is a game, not a pack. Phases 1-3 took several sessions
each; expect Steps A-H to take many sessions at roughly $2-10 each. Ship the
$39 pack first (Phase 4) — it earns while the game grows. The game demo then
becomes the pack's best advertisement.

## Ready brief for the next session (paste into Ghost Code)
Build Step A of GAP-LIST-FULL-GAME.md in this repo. CharacterBody2D controller
in godot/game/: gravity 900, jump velocity -320, variable jump (release cuts
velocity), coyote 0.1s, buffer 0.1s. TileSet from out-ruins atlas with physics
layers; slopes walkable; one-way platforms. Camera2D follow with look-ahead 40px
and deadzone. Wire roll to the existing i-frame rules. Headless tests:
test_controller.gd (jump height, coyote, buffer, slope walk) + CI step. Keep the
slice playable and every existing test green. One step per commit.
