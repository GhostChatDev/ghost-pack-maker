extends RefCounted
## Phase 2 "Depth" (PLAN-RUINS-PRO.md items 27-31), original art drawn in code.
## Two biomes x 4 parallax layers (sky, mid ruins, near ruins, foreground strip),
## ambient animation strips, a soft light-shaft sprite and normal maps generated
## from tile shading. Backgrounds and strips are wide, not tiles; only the water
## tile wraps. All randomness is seeded so every build is identical.
const Draw = preload("res://tools/draw.gd")
const RuinsArt = preload("res://tools/ruins_art.gd")

const W := 256
const H := 144
const BIOMES := ["sunken", "court"]
# sky gradient, cloud, far silhouette, mid stone (+dark), near stone (+dark), grass
const PAL := {
	"sunken": ["1b2a4a", "5d7fb5", "8fa8d0", "4a5d8a", "3a4a72", "2c3a5e", "232f4d", "1a2338", "141b2c", "3d5a50"],
	"court": ["8fc3d9", "dcecd8", "f2ead0", "8a7f66", "776c55", "5c5342", "5f5442", "4a4133", "2e2820", "7d9b4e"],
}


static func build() -> Dictionary:
	var art: Dictionary = {}
	for b in BIOMES:
		var p: Array = PAL[b]
		art["bg_%s_far" % b] = _layer(b, 0, p)
		art["bg_%s_mid" % b] = _layer(b, 1, p)
		art["bg_%s_near" % b] = _layer(b, 2, p)
		art["bg_%s_fore" % b] = _fore(p)
	for f in range(1, 5):
		art["amb_birds_%02d" % f] = _birds(f)
		art["amb_leaves_%02d" % f] = _leaves(f)
		art["amb_shimmer_%02d" % f] = _shimmer(f)
	for f in range(1, 4):
		art["amb_motes_%02d" % f] = _motes(f)
	art["fx_light_shaft"] = _shaft()
	var terrain: Dictionary = RuinsArt.build()
	for n in terrain:
		if String(n).begins_with("tile_"):
			art[n + "_normal"] = _normal(terrain[n])
	return art


## layer 0 = sky + far city silhouette, 1 = mid ruined columns/arches,
## 2 = near broken walls and dead trees. Ground band keeps the play area empty.
static func _layer(b: String, layer: int, p: Array) -> Image:
	var im := Draw.make(W, H)
	var seed_base: int = 100 + BIOMES.find(b) * 7 + layer * 31
	if layer == 0:
		for y in range(H):
			var t: float = float(y) / float(H)
			var c: Color = Color(p[0]).lerp(Color(p[1]), t)
			Draw.rect(im, 0, y, W, 1, c)
		# soft cloud bands
		for i in range(6):
			var cy: int = 10 + int(Draw.noise(i, 0, seed_base) * 40.0)
			var cw: int = 40 + int(Draw.noise(i, 1, seed_base) * 60.0)
			var cx: int = int(Draw.noise(i, 2, seed_base) * float(W))
			Draw.ellipse(im, cx, cy, cw / 2.0, 5.0, Color(p[2], 0.35))
		# far domed-city silhouette
		var x := 0
		while x < W:
			var bw: int = 10 + int(Draw.noise(x, 3, seed_base) * 18.0)
			var bh: int = 20 + int(Draw.noise(x, 4, seed_base) * 45.0)
			Draw.rect(im, x, H - 18 - bh, bw, bh + 18, Color(p[3]))
			if Draw.noise(x, 5, seed_base) > 0.6:
				Draw.ellipse(im, x + bw / 2.0, H - 18 - bh, bw / 2.0, 6.0, Color(p[3]))
			x += bw + 2
	else:
		var stone: String = p[5] if layer == 1 else p[7]
		var dark: String = p[6] if layer == 1 else p[8]
		var n_cols: int = 5 if layer == 1 else 3
		for i in range(n_cols):
			var cx: int = 12 + int(float(i) * (W - 24) / float(n_cols) + Draw.noise(i, 6, seed_base) * 10.0)
			var ch: int = (30 if layer == 1 else 55) + int(Draw.noise(i, 7, seed_base) * 25.0)
			var cw: int = 8 if layer == 1 else 14
			Draw.rect(im, cx, H - 14 - ch, cw, ch + 14, Color(stone))
			Draw.rect(im, cx + cw - 2, H - 14 - ch, 2, ch + 14, Color(dark))
			# broken top: chip pixels out
			for k in range(cw):
				if Draw.noise(cx + k, 8, seed_base) > 0.5:
					Draw.rect(im, cx + k, H - 14 - ch, 1, 3, Color(0, 0, 0, 0))
			if Draw.noise(i, 9, seed_base) > 0.5: # capital or arch stub
				Draw.rect(im, cx - 2, H - 14 - ch, cw + 4, 4, Color(stone))
		if layer == 2: # dead tree branches
			for i in range(2):
				var tx: int = 40 + i * 150
				Draw.rect(im, tx, H - 70, 4, 70, Color(dark))
				Draw.rect(im, tx - 10, H - 62, 12, 2, Color(dark))
				Draw.rect(im, tx + 4, H - 52, 14, 2, Color(dark))
	Draw.rect(im, 0, H - 12, W, 12, Color(p[6] if layer > 0 else p[3]))
	return im


## foreground grass/branch strip, mostly see-through so play stays readable
static func _fore(p: Array) -> Image:
	var im := Draw.make(W, 32)
	for x in range(W):
		var gh: int = 3 + int(Draw.noise(x, 0, 999) * 6.0)
		Draw.rect(im, x, 32 - gh, 1, gh, Color(p[9]))
		if Draw.noise(x, 1, 999) > 0.93:
			Draw.rect(im, x, 32 - gh - 6, 1, 6, Color(p[9]).darkened(0.2))
	Draw.rect(im, 0, 0, 26, 2, Color(p[8]))
	Draw.rect(im, 20, 2, 14, 2, Color(p[8]))
	Draw.rect(im, W - 34, 0, 34, 2, Color(p[8]))
	return im


static func _birds(f: int) -> Image:
	var im := Draw.make(64, 16)
	for i in range(5):
		var bx: int = 4 + i * 12 + ((f * 3 + i * 5) % 6)
		var by: int = 3 + ((i * 7 + f * 2) % 8)
		var up: bool = (f + i) % 2 == 0
		Draw.rect(im, bx, by, 2, 1, Color("1a2338"))
		Draw.dot(im, bx - 1, by + (0 if up else 1), Color("1a2338"))
		Draw.dot(im, bx + 2, by + (0 if up else 1), Color("1a2338"))
	return im


static func _leaves(f: int) -> Image:
	var im := Draw.make(64, 64)
	for i in range(7):
		var lx: int = int((i * 11 + f * 4) % 60)
		var ly: int = int((i * 17 + f * 9) % 60)
		Draw.rect(im, lx, ly, 2, 2, Color("a3b18a") if i % 2 == 0 else Color("bc6c25"))
	return im


static func _motes(f: int) -> Image:
	var im := Draw.make(64, 64)
	for i in range(10):
		var mx: int = int((i * 13 + f * 2) % 62)
		var my: int = int((i * 23 + f * 5) % 62)
		Draw.dot(im, mx, my, Color("e0e1dd", 1.0 if (i + f) % 3 else 0.5))
	return im


static func _shimmer(f: int) -> Image:
	var im := Draw.make(16, 16)
	im.fill(Color("2a6f97"))
	for y in range(16):
		for x in range(16):
			if Draw.noise((x + f * 4) % 16, y, 55) > 0.85:
				Draw.dot(im, x, y, Color("8ecae6"))
	return im


## soft additive light shaft: the ONE sprite allowed soft alpha (not pixel art)
static func _shaft() -> Image:
	var im := Draw.make(32, 96)
	for y in range(96):
		var t: float = float(y) / 96.0
		var half: float = 4.0 + t * 10.0
		for x in range(32):
			var d: float = absf(x + 0.5 - 16.0) / half
			if d < 1.0:
				var a: float = (1.0 - d) * (1.0 - t) * 0.5
				im.set_pixel(x, y, Color(1.0, 0.95, 0.75, a))
	return im


## normal map from shading height: brighter pixel = raised. Standard tangent space.
static func _normal(src: Image) -> Image:
	var w: int = src.get_width()
	var h: int = src.get_height()
	var im := Draw.make(w, h)
	for y in range(h):
		for x in range(w):
			var hl: float = src.get_pixel((x - 1 + w) % w, y).get_luminance()
			var hr: float = src.get_pixel((x + 1) % w, y).get_luminance()
			var hu: float = src.get_pixel(x, (y - 1 + h) % h).get_luminance()
			var hd: float = src.get_pixel(x, (y + 1) % h).get_luminance()
			var nx: float = (hl - hr) * 2.0
			var ny: float = (hu - hd) * 2.0
			var v := Vector3(nx, ny, 1.0).normalized()
			im.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 1.0))
	return im
