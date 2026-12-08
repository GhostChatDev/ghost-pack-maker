#!/usr/bin/env python3
"""Review fix: the listing must not overclaim Unity support.
The Unity importer ships with the pack but has never been run inside a Unity
editor by us, so the listing must say 'Godot ready, Unity import script
included', not 'Godot/Unity ready'. New test file: the pre-existing
test_listing_sizes.py stays untouched.
    python3 python/test_listing_honesty.py
"""
import sys
from pathlib import Path


def main() -> None:
    text = Path("LISTING.md").read_text(encoding="utf-8")
    fails = 0
    if "Godot ready, Unity import script included" not in text:
        print("FAIL: listing must say 'Godot ready, Unity import script included'")
        fails += 1
    if "Godot/Unity ready" in text:
        print("FAIL: listing still overclaims 'Godot/Unity ready'")
        fails += 1
    # The honest note about editor-testing must survive somewhere in the listing.
    if "not been run inside a Unity editor" not in text:
        print("FAIL: listing must keep the honest Unity editor-testing note")
        fails += 1
    if fails == 0:
        print("LISTING HONESTY OK")
        sys.exit(0)
    sys.exit(1)


if __name__ == "__main__":
    main()
