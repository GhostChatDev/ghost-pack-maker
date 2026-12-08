"""Check layers.json reports the real size of every layer PNG.
Fails on the old layers.json (file + parallax only, no width/height).
Run: python3 python/test_layer_sizes.py <build folder>   (e.g. out-ruins)
"""
import json
import struct
import sys
from pathlib import Path


def png_size(data: bytes) -> tuple:
    # PNG IHDR: width and height are big-endian ints at bytes 16..24
    w, h = struct.unpack(">II", data[16:24])
    return w, h


def main(folder: str) -> None:
    root = Path(folder) / "pack"
    layers = json.loads((root / "layers.json").read_text())
    checks = 0
    fails = 0
    expected = {"far": (640, 360), "mid": (640, 360), "near": (640, 360), "fore": (640, 80)}
    if len(layers) != 8:
        print(f"FAIL: expected 8 layers, got {len(layers)}")
        fails += 1
    for name, entry in layers.items():
        checks += 1
        if "width" not in entry or "height" not in entry:
            print(f"FAIL: {name} has no width/height in layers.json")
            fails += 1
            continue
        real = png_size((root / entry["file"]).read_bytes())
        checks += 1
        if (entry["width"], entry["height"]) != real:
            print(f"FAIL: {name} json says {entry['width']}x{entry['height']}, PNG is {real[0]}x{real[1]}")
            fails += 1
        kind = name.rsplit("_", 1)[-1]
        checks += 1
        if real != expected[kind]:
            print(f"FAIL: {name} PNG is {real[0]}x{real[1]}, expected {expected[kind]}")
            fails += 1
    print(f"LAYER SIZES: {checks} checks, {fails} failed")
    sys.exit(1 if fails else 0)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "out-ruins")
