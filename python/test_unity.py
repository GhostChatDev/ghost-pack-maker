#!/usr/bin/env python3
"""Buyer check: the Unity path ships INSIDE the zip, complete and honest.

Run: python3 python/test_unity.py out/ruins/mossbound-ruins.zip
Fails (exit 1) if the importer or its README is missing, if the importer does
not read the pack's own JSON files, or if the honest 'not editor-tested' note
was dropped from the listing or the pack README.
"""
import re
import sys
import zipfile

checks = 0
failures = []


def check(ok: bool, what: str) -> None:
    global checks
    checks += 1
    if not ok:
        failures.append(what)


def main(path: str) -> None:
    with zipfile.ZipFile(path) as z:
        files = set(z.namelist())
        check("unity/README.md" in files, "unity/README.md missing from zip")
        check("unity/Editor/MossboundImporter.cs" in files,
              "unity/Editor/MossboundImporter.cs missing from zip")
        if failures:
            return
        cs = z.read("unity/Editor/MossboundImporter.cs").decode("utf-8")
        md = z.read("unity/README.md").decode("utf-8")
        readme = z.read("README.txt").decode("utf-8")

    # The importer must read the pack's own files, not invented ones.
    for token in ['"atlas.png"', '"atlas.json"', '"animations.json"']:
        check(token in cs, "importer does not reference " + token)
    check("SpriteImportMode.Multiple" in cs, "importer does not slice the atlas")
    check("FilterMode.Point" in cs, "importer does not set point filtering")
    check("AnimationClip" in cs, "importer does not build animation clips")
    check("#if UNITY_EDITOR" in cs and "#endif" in cs,
          "importer must be editor-only (#if UNITY_EDITOR guard)")
    # Y flip: Unity rects count from bottom-left, atlas.json from top-left.
    check(re.search(r"atlasH\s*-\s*\w+\s*-\s*\w+", cs) is not None,
          "importer does not flip the Y axis for Unity rects")
    # Honesty: the not-editor-tested note must survive everywhere buyers read.
    check("not been run inside a" in cs.lower() or "NOT been run inside a" in cs,
          "importer lost its honest not-editor-tested note")
    check("not been run inside a Unity editor" in md,
          "unity/README.md lost its honest note")
    check("unity/" in readme, "pack README.txt does not mention the unity/ folder")
    check("2021.3" in md and "2021.3" in readme,
          "Unity version requirement (2021.3 LTS) missing")
    check("singles/" in md, "unity/README.md does not offer the singles/ fallback")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "out/ruins/mossbound-ruins.zip")
    if failures:
        for f in failures:
            print("FAIL -", f)
        print("UNITY TESTS: %d checks, %d failed" % (checks, len(failures)))
        sys.exit(1)
    print("UNITY TESTS: %d checks, 0 failed" % checks)
