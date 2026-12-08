extends RefCounted
## Phase 2 "Depth" (PLAN-RUINS-PRO.md items 27-31), original art drawn in code.
## Two biomes x 4 parallax layers (sky, mid ruins, near ruins, foreground strip),
## ambient animation strips, a soft light-shaft sprite and normal maps generated
## from tile shading. Backgrounds are 640x360 so the game draws them 1:1 (no
## stretching blur); the store cover scales them exactly 2x. All randomness is
## seeded so every build is identical.
const Draw = preload("res://tools/draw.gd")
const RuinsArt = preload("res://tools/ruins_art.gd")

const W := 640
const H := 360
const BIOMES := ["sunken", "court"]
# sky gradient, cloud, far silhouette, far accent, mid stone (+dark), near stone (+dark), grass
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


## layer 0 = sky + domed city skyline, 1 = aqueduct, columns, clock tower and
## roofed houses, 2 = broken brick walls, dead trees and ivy. Ground band keeps
## the play area empty.
static func _layer(b: String, layer: int, p: Array) -> Image:
	var im := Draw.make(W, H)
	var seed_base: int = 100 + BIOMES.find(b) * 7 + layer * 31
	if layer == 0:
		_skyline(im, p, seed_base)
	elif layer == 1:
		_midtown(im, p, seed_base)
	else:
		_nearruins(im, p, seed_base)
	Draw.rect(im, 0, H - 30, W, 30, Color(p[6] if layer > 0 else p[3]))
	return im


## far layer: gradient sky, cloud bands, domed towers with spires and lit windows
static func _skyline(im: Image, p: Array, sb: int) -> void:
	for y in range(H):
		var t: float = float(y) / float(H)
		Draw.rect(im, 0, y, W, 1, Color(p[0]).lerp(Color(p[1]), t))
	for i in range(12):
		var cy: int = 16 + int(Draw.noise(i, 0, sb) * 110.0)
		var cw: int = 90 + int(Draw.noise(i, 1, sb) * 170.0)
		var cx: int = int(Draw.noise(i, 2, sb) * float(W))
		Draw.ellipse(im, cx, cy, cw / 2.0, 9.0, Color(p[2], 0.30))
		Draw.ellipse(im, cx + cw / 4, cy + 5, cw / 3.0, 6.0, Color(p[2], 0.22))
	var x := 0
	while x < W:
		var bw: int = 26 + int(Draw.noise(x, 3, sb) * 44.0)
		var bh: int = 55 + int(Draw.noise(x, 4, sb) * 115.0)
		var top: int = H - 44 - bh
		Draw.rect(im, x, top, bw, bh + 44, Color(p[3]))
		Draw.rect(im, x + bw - 4, top, 4, bh + 44, Color(p[3]).darkened(0.2))
		var roll: float = Draw.noise(x, 5, sb)
		if roll > 0.55: # dome + spire
			Draw.ellipse(im, x + bw / 2.0, top, bw / 2.0 - 2, 14.0, Color(p[3]))
			Draw.rect(im, x + bw / 2 - 1, top - 24, 2, 14, Color(p[3]))
			Draw.dot(im, x + bw / 2 - 1, top - 26, Color(p[4]))
		elif roll > 0.3: # stepped roofline
			Draw.rect(im, x + 4, top - 6, bw - 8, 6, Color(p[3]))
			Draw.rect(im, x + 10, top - 11, bw - 20, 5, Color(p[3]))
		# sparse lit windows
		for wy in range(top + 10, H - 50, 14):
			for wx in range(x + 5, x + bw - 6, 9):
				if Draw.noise(wx, wy, sb) > 0.78:
					Draw.rect(im, wx, wy, 2, 4, Color(p[4]))
		x += bw + 3


## mid layer: aqueduct with cut arches, broken columns, a clock tower, houses
static func _midtown(im: Image, p: Array, sb: int) -> void:
	var stone := Color(p[5])
	var dark := Color(p[6])
	# aqueduct: solid band, then arch openings cut out of it
	var deck: int = H - 128
	Draw.rect(im, 0, deck, W, H - 30 - deck, stone)
	Draw.rect(im, 0, deck, W, 4, dark)
	Draw.rect(im, 0, deck + 4, W, 2, stone.lightened(0.12))
	var ax := 8
	while ax + 46 < W:
		Draw.rect(im, ax + 12, deck + 34, 30, H - 30 - deck - 34, Color(0, 0, 0, 0))
		Draw.ellipse(im, ax + 27, deck + 34, 15.0, 15.0, Color(0, 0, 0, 0))
		Draw.rect(im, ax, deck + 8, 3, H - 38 - deck, dark) # pier shading
		ax += 46
	# broken columns in front of the aqueduct
	for i in range(6):
		var cx: int = 24 + int(float(i) * (W - 60) / 6.0 + Draw.noise(i, 6, sb) * 22.0)
		var ch: int = 80 + int(Draw.noise(i, 7, sb) * 70.0)
		var cw := 18
		Draw.rect(im, cx, H - 30 - ch, cw, ch, stone)
		Draw.rect(im, cx + cw - 4, H - 30 - ch, 4, ch, dark)
		Draw.rect(im, cx + 2, H - 30 - ch, 2, ch, stone.lightened(0.1))
		for k in range(cw): # chipped broken top
			if Draw.noise(cx + k, 8, sb) > 0.5:
				Draw.rect(im, cx + k, H - 30 - ch, 1, 7, Color(0, 0, 0, 0))
		if Draw.noise(i, 9, sb) > 0.45: # capital
			Draw.rect(im, cx - 4, H - 30 - ch, cw + 8, 8, stone)
			Draw.rect(im, cx - 4, H - 30 - ch + 8, cw + 8, 2, dark)
	# clock tower
	var tx: int = W - 150
	Draw.rect(im, tx, H - 240, 36, 210, stone)
	Draw.rect(im, tx + 30, H - 240, 6, 210, dark)
	for r in range(5): # stepped pointed roof
		Draw.rect(im, tx + 2 + r * 3, H - 244 - (4 - r) * 5, 32 - r * 6, 6, dark)
	Draw.ellipse(im, tx + 18, H - 214, 10.0, 10.0, Color(p[2]))
	Draw.ellipse(im, tx + 18, H - 214, 8.0, 8.0, Color(p[1]))
	Draw.rect(im, tx + 17, H - 220, 2, 7, dark) # clock hands
	Draw.rect(im, tx + 18, H - 214, 6, 2, dark)
	for wy in range(H - 190, H - 60, 26):
		Draw.rect(im, tx + 8, wy, 5, 10, dark)
		Draw.rect(im, tx + 22, wy, 5, 10, dark)
	# roofed houses along the base
	for i in range(4):
		var hx: int = 30 + i * 150 + int(Draw.noise(i, 10, sb) * 30.0)
		var hw: int = 64 + int(Draw.noise(i, 11, sb) * 30.0)
		var hh: int = 42 + int(Draw.noise(i, 12, sb) * 22.0)
		Draw.rect(im, hx, H - 30 - hh, hw, hh, stone.lightened(0.06))
		for r in range(6): # pitched tile roof
			Draw.rect(im, hx - 4 + r * 4, H - 34 - hh - (5 - r) * 4, hw + 8 - r * 8, 4, Color(p[4]))
		for wx in range(hx + 8, hx + hw - 10, 18):
			Draw.rect(im, wx, H - 30 - hh + 12, 7, 10, dark)
			Draw.rect(im, wx + 1, H - 30 - hh + 13, 5, 3, Color(p[2], 0.8))
		Draw.rect(im, hx + hw / 2 - 5, H - 52, 10, 22, dark) # door


## near layer: broken brick walls with mortar lines, dead trees, hanging ivy
static func _nearruins(im: Image, p: Array, sb: int) -> void:
	var stone := Color(p[7])
	var dark := Color(p[8])
	var grass := Color(p[9])
	# broken wall segments with a jagged top and brick mortar
	var x := 0
	while x < W:
		var ww: int = 60 + int(Draw.noise(x, 20, sb) * 90.0)
		var wh: int = 40 + int(Draw.noise(x, 21, sb) * 80.0)
		for k in range(ww):
			var ch: int = wh - int(Draw.noise(x + k, 22, sb) * 14.0)
			Draw.rect(im, x + k, H - 30 - ch, 1, ch, stone)
		for by in range(H - 30 - wh + 14, H - 30, 8): # mortar rows
			Draw.rect(im, x, by, ww, 1, dark)
			var off: int = 0 if (by / 8) % 2 == 0 else 8
			for bx in range(x + off, x + ww, 16):
				Draw.rect(im, bx, by, 1, 8, dark)
		# ivy strands hanging over the wall top
		for i in range(3):
			var ix: int = x + 8 + int(Draw.noise(x + i, 23, sb) * float(ww - 16))
			var ilen: int = 14 + int(Draw.noise(x + i, 24, sb) * 26.0)
			for j in range(ilen):
				var sway: int = int(sin(float(j) * 0.5) * 2.0)
				Draw.dot(im, ix + sway, H - 30 - wh + 10 + j, grass.darkened(0.15))
				if j % 3 == 0:
					Draw.dot(im, ix + sway + 1, H - 30 - wh + 10 + j, grass)
		x += ww + 18 + int(Draw.noise(x, 25, sb) * 40.0)
	# dead trees: trunk with recursive-looking bare branches
	for i in range(3):
		var tx: int = 40 + int(float(i) * (W - 80) / 3.0 + Draw.noise(i, 26, sb) * 50.0)
		var th: int = 90 + int(Draw.noise(i, 27, sb) * 60.0)
		Draw.rect(im, tx, H - 30 - th, 5, th, dark)
		Draw.rect(im, tx + 4, H - 30 - th, 1, th, stone)
		for br in range(4):
			var by: int = H - 30 - th + 10 + br * (th / 5)
			var dir: int = -1 if br % 2 == 0 else 1
			var blen: int = 16 + int(Draw.noise(i, 28 + br, sb) * 20.0)
			for j in range(blen):
				Draw.dot(im, tx + 2 + dir * j, by - j / 2, dark)
				if j > blen / 2 and j % 4 == 0:
					Draw.dot(im, tx + 2 + dir * j, by - j / 2 - 2, dark)


## foreground strip: W x 80, drawn 1:1 by the game (no stretch). Grass tufts,
## small stones and a shaded soil band; transparent above the grass line.
static func _fore(p: Array) -> Image:
	var im := Draw.make(W, 80)
	var grass := Color(p[9])
	Draw.rect(im, 0, 50, W, 30, grass.darkened(0.35))
	Draw.rect(im, 0, 50, W, 3, grass.darkened(0.15))
	Draw.rect(im, 0, 68, W, 12, Color(p[8])) # soil band under the grass
	for x in range(0, W, 5):
		var h: int = 6 + int(Draw.noise(x, 30, 77) * 14.0)
		Draw.rect(im, x, 50 - h, 2, h, grass.darkened(0.1))
		if Draw.noise(x, 32, 77) > 0.6: # a second, lighter blade
			Draw.rect(im, x + 3, 50 - h / 2, 1, h / 2, grass)
		if Draw.noise(x, 31, 77) > 0.8:
			Draw.rect(im, x + 2, 44, 4, 6, Color(p[8]))
			Draw.rect(im, x + 2, 44, 4, 1, Color(p[7])) # stone top highlight
	return im


## ambient strips: small seeded sprites, frames differ only by pose
static func _birds(f: int) -> Image:
	var im := Draw.make(64, 24)
	var wing: int = [-3, -1, 2, -1][f - 1]
	for i in range(3):
		var bx: int = 8 + i * 20
		var by: int = 6 + (i % 2) * 6
		Draw.rect(im, bx, by, 4, 2, Color("1a2338"))
		Draw.rect(im, bx - 3, by + wing, 3, 1, Color("1a2338"))
		Draw.rect(im, bx + 4, by + wing, 3, 1, Color("1a2338"))
	return im


static func _leaves(f: int) -> Image:
	var im := Draw.make(64, 32)
	for i in range(4):
		var lx: int = (10 + i * 15 + f * 3) % 60
		var ly: int = (4 + i * 7 + f * 5) % 28
		var c := Color("7d9b4e") if i % 2 == 0 else Color("5f7a3a")
		Draw.rect(im, lx, ly, 3, 2, c)
		Draw.dot(im, lx + 1, ly + 2, c.darkened(0.2))
	return im


## shimmer wraps seamlessly: highlights follow a full sine period across W
static func _shimmer(f: int) -> Image:
	var im := Draw.make(64, 8)
	for x in range(64):
		var phase: float = TAU * float(x) / 64.0 + TAU * float(f - 1) / 4.0
		if sin(phase) > 0.55:
			Draw.rect(im, x, 2, 1, 1, Color("bfe3ea"))
		if sin(phase + 1.7) > 0.7:
			Draw.rect(im, x, 5, 1, 1, Color("8fc3d9", 0.5))
	return im


static func _motes(f: int) -> Image:
	var im := Draw.make(32, 32)
	for i in range(5):
		var mx: int = int(Draw.noise(i, f, 55) * 30.0)
		var my: int = int(Draw.noise(i, f + 9, 55) * 30.0)
		Draw.dot(im, mx, my, Color("f2ead0"))
	return im


## soft vertical light shaft: alpha fades at both edges and towards the bottom
static func _shaft() -> Image:
	var im := Draw.make(64, 240)
	for x in range(64):
		var edge: float = 1.0 - absf(float(x) - 32.0) / 32.0
		for y in range(240):
			var a: float = edge * edge * (1.0 - float(y) / 300.0) * 0.35
			im.set_pixel(x, y, Color(1.0, 0.95, 0.75, a))
	return im


## normal map from tile shading: brightness gradient, wrapped at the edges so
## the normals tile seamlessly too. Flat/transparent pixels get a flat normal.
static func _normal(src: Image) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var im := Draw.make(w, h)
	for y in range(h):
		for x in range(w):
			var l := _height(src, (x - 1 + w) % w, y)
			var r := _height(src, (x + 1) % w, y)
			var u := _height(src, x, (y - 1 + h) % h)
			var d := _height(src, x, (y + 1) % h)
			var nx: float = clampf((l - r) * 2.0, -1.0, 1.0)
			var ny: float = clampf((u - d) * 2.0, -1.0, 1.0)
			im.set_pixel(x, y, Color(nx * 0.5 + 0.5, ny * 0.5 + 0.5, 1.0, 1.0))
	return im


static func _height(src: Image, x: int, y: int) -> float:
	var c := src.get_pixel(x, y)
	return c.get_luminance() * c.a
