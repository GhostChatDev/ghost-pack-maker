Mossbound Ruins v1.0.0

177 images, 16x16 px terrain and 32x32 px character frames, one atlas (atlas.png + atlas.json).

Setup in 3 steps (Godot 4):
1. Copy this folder into your project.
2. For sharp pixels, open Project > Project Settings > Rendering > Textures and set Canvas Textures > Default Texture Filter to Nearest. (Or select one node and set CanvasItem > Texture > Filter to Nearest.)
3. Place ground_left, ground_middle and ground_right side by side; repeat the middle to extend a ledge. Use the platform pieces the same way. Stack pillar pieces and add decorations on a separate layer. Set up collision shapes yourself. Use animations.json for the wanderer and the sentry, wisp and bruiser enemies. Enemy idle, run and attack have four frames each; hurt has one pose. Fight animations are art only; add combat and collisions in your game.

Folder singles/ has every image on its own. The atlas JSON includes trimmed frame positions and original sizes.
