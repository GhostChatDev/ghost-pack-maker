Tidepool Town v1.0.0

15 images, 16x16 px, one atlas (atlas.png + atlas.json).

Setup in 3 steps (Godot 4):
1. Copy this folder into your project.
2. For sharp pixels, open Project > Project Settings > Rendering > Textures and set Canvas Textures > Default Texture Filter to Nearest. (Or select one node and set CanvasItem > Texture > Filter to Nearest.)
3. Use animations.json for frame names and speeds (crab_walk 8 fps, coin_spin 10 fps).

Folder singles/ has every image on its own. The atlas JSON includes trimmed frame positions and original sizes.
