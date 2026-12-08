"""Checks the buyer guide text. Run: python3 python/test_guide.py"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import make_guide  # noqa: E402

text = " ".join(make_guide.SETUP_STEPS)
assert len(make_guide.SETUP_STEPS) == 3, "setup must stay 3 steps"
assert "Import dock" not in text, "Godot 4 has no Filter option in the Import dock"
assert "Reimport" not in text, "no Reimport step is needed for filtering"
assert "Default Texture Filter" in text, "must name the real Godot 4 project setting"
assert "CanvasItem" in text, "must name the per-node setting"
print("guide text OK")
