"""Review fix: LISTING.md must state the real background size (640x360).
The old text said 256x144 while the pack ships 640x360 layers."""
import sys
from pathlib import Path


def main() -> None:
    text = Path("LISTING.md").read_text(encoding="utf-8")
    fails = 0
    line = next((l for l in text.splitlines() if "parallax background scenes" in l), "")
    if not line:
        print("FAIL: LISTING.md has no parallax background line")
        fails += 1
    elif "256" in line or "144" in line:
        print("FAIL: listing still claims 256x144 backgrounds:", line.strip())
        fails += 1
    elif "640" not in line or "360" not in line:
        print("FAIL: listing does not state 640x360:", line.strip())
        fails += 1
    if fails == 0:
        print("LISTING SIZES OK")
        sys.exit(0)
    sys.exit(1)


if __name__ == "__main__":
    main()
