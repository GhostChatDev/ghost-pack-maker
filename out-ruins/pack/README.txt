Mossbound Ruins v1.0.0

21 images, 16x16 px, one atlas (atlas.png + atlas.json).

Setup in 3 steps (Godot 4):
1. Copy this folder into your project.
2. For sharp pixels, open Project > Project Settings > Rendering > Textures and set Canvas Textures > Default Texture Filter to Nearest. (Or select one node and set CanvasItem > Texture > Filter to Nearest.)
3. Use ground_left, ground_middle and ground_right side by side; repeat the middle piece to extend a ledge. Use the platform pieces the same way for floating platforms. Stack pillar base, middle and top; place decorations on a separate layer. Set up collision shapes in Godot yourself.

Folder singles/ has every image on its own. The atlas JSON includes trimmed frame positions and original sizes.
