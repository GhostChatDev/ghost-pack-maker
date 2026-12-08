# Ghost Pack Maker

Makes the "Tidepool Town" 2D game asset pack from code (Godot 4, no GPU, no network), checks it, and writes a buyer guide PDF. All art is drawn by the scripts, so it is original.

## Run it (Godot 4.x and Python 3 with `reportlab` and `pillow`)

```bash
godot --headless --path godot --script res://tools/build_pack.gd -- "$PWD/out"
godot --headless --path godot --script res://tools/verify_pack.gd -- "$PWD/out/tidepool-town.zip"
pip install reportlab pillow
python3 python/make_guide.py out out/guide.pdf
```

- `build_pack.gd`: draws the art, runs the QA checks, trims and packs one atlas, writes the JSON, preview and zip.
- `verify_pack.gd`: reopens the zip and checks every file and every frame.
- `make_guide.py`: makes the PDF from the real pack files.

GitHub runs these three steps on every push (`.github/workflows/pack.yml`) and keeps the zip and PDF as a download.

---
<img src="https://ghostchat.tech/icons/ghost-code-dev.png" width="20" height="20" alt="" align="top"> Built by [Ghost Code Dev](https://ghostchat.tech)
