# Mossbound Ruins in Unity

One editor script turns the pack into ready-to-use sprites and animation clips.

**Needs:** Unity 2021.3 LTS or newer, any 2D project. No packages to install.

## Setup (3 steps)

1. Copy this whole `unity/` folder into your project's `Assets/` folder.
2. From the pack, copy `atlas.png`, `atlas.json` and `animations.json` into
   `Assets/MossboundRuins/` (create that folder).
3. Menu: **Tools > Mossbound Ruins > Import pack**.

The script then:
- sets the atlas to Sprite (Multiple), **Point filtering**, no mipmaps, no
  compression, so pixels stay sharp;
- slices one sprite per frame using `atlas.json` (it flips the Y axis for you,
  because Unity counts rects from the bottom-left);
- builds one `AnimationClip` per animation in `Assets/MossboundRuins/Clips/`,
  at the pack's own fps, with the loop flag from `animations.json`.

Drop a clip on any GameObject with a SpriteRenderer (it needs an Animator or
Animation component) and it plays.

## Honest note

This script ships with the pack but has **not been run inside a Unity editor
by us** — we build and test in Godot. It uses only stable editor APIs
(`TextureImporter`, `SpriteMetaData`, `AnimationClip`). If anything fails on
your Unity version, the `singles/` folder in the zip holds every frame as its
own PNG: drag those in and set **Filter Mode: Point** yourself. That path
works in every engine, always.

## The painted style and background layers

The wide parallax scenes (`layers/`, `layers/painted/`) are plain PNGs — drag
them in like any texture, set Filter Mode to Point (or Bilinear for the
painted set, it is soft on purpose), and scroll them with the factors in
`layers.json` / `painted.json`.
