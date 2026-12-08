# Ghost Pack Maker

Generates two original pixel-art packs in Godot 4, without a GPU or network connection: **Tidepool Town** and **Mossbound Ruins**. The ruins pack includes terrain, decorations, a sword-wielding wanderer and three original enemies. Movement and attack frames are artwork only; add gameplay and collisions in your own project.

## Build the packs

Run these commands from the repository root with Godot 4.x and Python 3 installed. Use a separate output folder for each pack.

```bash
# Tidepool Town
godot --headless --path godot --script res://tools/build_pack.gd -- "$PWD/out/tidepool"
godot --headless --path godot --script res://tools/verify_pack.gd -- "$PWD/out/tidepool/tidepool-town.zip"

# Mossbound Ruins
godot --headless --path godot --script res://tools/build_pack.gd -- "$PWD/out/ruins" ruins
godot --headless --path godot --script res://tools/verify_pack.gd -- "$PWD/out/ruins/mossbound-ruins.zip"
python3 python/test_ruins.py out/ruins/mossbound-ruins.zip
```

Each folder contains a zip, a checkerboard preview and a QA report. The zip contains individual PNGs, an atlas and its JSON, animation names and speeds, instructions, and the art licence. Review the preview and warnings before shipping; automatic checks do not replace a visual review.

For a Tidepool PDF guide, install `reportlab` and `pillow`, then run:

```bash
python3 -m pip install reportlab pillow
python3 python/test_guide.py
python3 python/make_guide.py out/tidepool out/tidepool/guide.pdf
```

## Play the story slice

Story 1, **The Lantern Debt**: one story screen, three zones, and the Wisp Mother. The lantern's light is how you see and how the wisps find you; the boss can only be beaten with the light out.

```bash
godot --headless --path godot --script res://game/test_state.gd   # 16 rule tests
godot --path godot res://game/main.tscn                          # play (windowed)
```

Controls: arrows move, L toggles the lantern, Space swings, F5 saves, F9 loads, R restarts after a win or death, any key dismisses the story screen.

**Not built yet** (on purpose, next stages): jumping and platform collision (the slice is a flat walk), sound, enemy attack animations in play, more weapons, zones 4+, the other four stories, and a web export.

## Use a pack in Godot 4

1. Unzip the pack and copy its folder into your Godot project.
2. Set **Project Settings → Rendering → Textures → Canvas Textures → Default Texture Filter** to **Nearest**, or set a node's CanvasItem texture filter to Nearest.
3. Use the PNGs in `singles/`, or use `atlas.json` to locate atlas frames. Use `animations.json` to set up frame order, speed and looping. Add collision shapes and gameplay yourself.

GitHub Actions builds and verifies both packs on each push. Download `tidepool-town` or `mossbound-ruins` from the Build pack workflow run's artifacts; the Tidepool artifact also includes the PDF guide.

---
<img src="https://ghostchat.tech/icons/ghost-code-dev.png" width="20" height="20" alt="" align="top"> Built by [Ghost Code Dev](https://ghostchat.tech)
