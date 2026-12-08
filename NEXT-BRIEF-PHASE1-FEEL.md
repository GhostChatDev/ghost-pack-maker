# Next build: Phase 1 "Feel" (paste into a new Ghost Code session)

Repo: GhostChatDev/ghost-pack-maker. Budget: $4. Mode: Build. Agent: Ghost Architect or Ghost Gamer.

The full 43-item list is in PLAN-RUINS-PRO.md. This brief is ONLY Phase 1, items 1-13 and 20-26.
Do not start Phase 2 or 3. Original art only: never copy Dead Cells sprites, names or levels.

```text
Continue the Mossbound Ruins pack in this repo. Read godot/tools/hero_art.gd,
enemy_art.gd, build_pack.gd and out-ruins/pack/animations.json first. Keep the
existing names and the wanderer's palette. Build on them; do not rewrite them.

1. Hero frames (godot/tools/hero_art.gd, split into hero_motion.gd if it gets long):
   jump_launch 2f, jump_rise 2f, jump_apex 1f, fall 2f, land 3f,
   roll 6f (2 afterimage frames), attack1/attack2/attack3 4f each,
   heavy 6f, air_slam 4f, wall_slide 2f, wall_jump 2f, ledge_climb 4f,
   knockback 2f, death 6f, heal 6f, run_start 2f, run_stop 2f,
   scarf overlay 4f (separate strip, follows any pose).
2. Combat-feel data and shaders, shipped in the pack:
   - animations.json: add "hitstop" (2-4 frames) and "shake" per attack clip.
   - shaders/hit_flash.gdshader, dissolve.gdshader, afterimage.gdshader (Godot 4).
   - VFX strips: slash_arc 6f, spark 4f, dust 4f, damage digits 0-9 + crit.
3. Wire every new clip into build_pack.gd FPS/ONE_SHOT lists, the pack README,
   and python/test_ruins.py (frame sizes match, loop flags right, every frame
   in the atlas, every animation frame exists).
4. One demo scene godot/demo/feel.tscn: wanderer on a small ledge, keys for
   run, roll, 3-hit combo, heavy, jump, wall jump; hit-stop and shake on hit.
   Headless load test in .github/workflows/pack.yml next to the existing steps.
5. Update out-ruins snapshots by running the build. Commit; check_ci must pass.

Done means: build + QA pass; new clips appear in animations.json with correct
loop/hitstop; test_ruins.py passes; feel.tscn loads headless; CI green.
Stop after Phase 1 and report real test output.
```

After it passes: Phase 2 "Depth" (parallax layers, normal maps) is the next $2-4
task, then Phase 3 "World", then Phase 4 "Ship" (itch.io + Gumroad, $39 bundle).
