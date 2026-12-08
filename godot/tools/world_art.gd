extends RefCounted
## Phase 3 World: slopes, corners, caps, columns, arch, floating islands and
## decorations, plus two recolored biomes. Original shapes, drawn by code,
## same palette as ruins_art.gd. Deterministic (Draw.noise, seed 7).
const Draw = preload("res://tools/draw.gd")
const Ruins = preload("res://tools/ruins_art.gd")
const SEED := 7
const DIRT := Color("b07850")
const RED := Color("a02030")

## Recolor maps: exact palette colour -> biome colour. Other colours stay.
const TWILIGHT := {
	Ruins.INK: Color("1a1a2e"), Ruins.SHADOW: Color("2a2350"),
	Ruins.STONE: Color("3a4a5a"), Ruins.LIGHT: Color("6a7aa0"),
	Ruins.MOSS_D: Color("4a3a80"), Ruins.MOSS: Color("6a4fa0"),
	Ruins.MOSS_L: Color("9a7ac8"), Ruins.SKY: Color("3a6fb0"),
	DIRT: Color("4a3a60"),
}
const SUNLIT := {
	Ruins.INK: Color("4a3a30"), Ruins.SHADOW: Color("8a7868"),
	Ruins.STONE: Color("a89888"), Ruins.LIGHT: Color("c8b8a8"),
	Ruins.MOSS_D: Color("6a8a30"), Ruins.MOSS: Color("8ab040"),
	Ruins.MOSS_L: Color("b0c860"), Ruins.SKY: Color("8fd0f0"),
	DIRT: Color("d08040"),
}


static func build() -> Dictionary:
	var art := {
		"world_slope_left": _slope(false),
		"world_slope_right": _slope(true),
		"world_corner_inner_tl": _inner("tl"),
		"world_corner_inner_tr": _inner("tr"),
		"world_corner_inner_bl": _inner("bl"),
		"world_corner_inner_br": _inner("br"),
		"world_corner_outer_tl": _outer(false),
		"world_corner_outer_tr": _outer(true),
		"world_cap_left": _cap("left"),
		"world_cap_right": _cap("right"),
		"world_cap_single": _cap("single"),
		"world_column_top": _column("top"),
		"world_column_mid": _column("mid"),
		"world_column_base": _column("base"),
		"world_platform_thin": _thin(),
		"world_arch": _arch(),
		"world_island_small": _island(32, 32, false),
		"world_island_wide": _island(64, 32, true),
		"world_island_point": _island(32, 48, false),
		"decor_bush": _bush(),
		"decor_fern": _fern(),
		"decor_grass_tuft": _tuft(),
		"decor_mushroom_pair": _mushrooms(),
		"decor_dead_branch": _branch(),
		"decor_banner_red": _banner(),
		"decor_pot_plant": _pot(),
		"decor_ivy_strip": _ivy(),
		"decor_lantern_post": _post(),
	}
	return art


## twilight_* and sunlit_* copies of every world_ piece, same shapes.
static func biomes(base: Dictionary) -> Dictionary:
	var out := {}
	for n in base:
		if not String(n).begins_with("world_"):
			continue
		var short: String = String(n).trim_prefix("world_")
		out["twilight_" + short] = _recolor(base[n], TWILIGHT)
		out["sunlit_" + short] = _recolor(base[n], SUNLIT)
	return out


static func palettes() -> Dictionary:
	var p := {"base": {
		"ink": Ruins.INK.to_html(false), "shadow": Ruins.SHADOW.to_html(false),
		"stone": Ruins.STONE.to_html(false), "light": Ruins.LIGHT.to_html(false),
		"moss_dark": Ruins.MOSS_D.to_html(false), "moss": Ruins.MOSS.to_html(false),
		"moss_light": Ruins.MOSS_L.to_html(false), "dirt": DIRT.to_html(false),
	}}
	for pair in [["twilight", TWILIGHT], ["sunlit", SUNLIT]]:
		var m: Dictionary = {}
		for c in pair[1]:
			m[(c as Color).to_html(false)] = (pair[1][c] as Color).to_html(false)
		p[pair[0]] = m
	return p


static func _recolor(src: Image, map: Dictionary) -> Image:
	var im: Image = src.duplicate()
	for y in range(im.get_height()):
		for x in range(im.get_width()):
			var c: Color = im.get_pixel(x, y)
			if c.a > 0.0 and map.has(c):
				im.set_pixel(x, y, map[c])
	return im


static func _stone(im: Image, x: int, y: int) -> void:
	var n: float = Draw.noise(x, y, SEED)
	var c: Color = Ruins.STONE
	if n < 0.18:
		c = Ruins.SHADOW
	elif n > 0.86:
		c = Ruins.LIGHT
	Draw.dot(im, x, y, c)


static func _grass(im: Image, x: int, y: int) -> void:
	var n: float = Draw.noise(x, y, SEED + 1)
	Draw.dot(im, x, y, Ruins.MOSS_L if n > 0.75 else (Ruins.MOSS_D if n < 0.2 else Ruins.MOSS))


## 45-degree ramp. right = surface rises towards the right edge.
static func _slope(right: bool) -> Image:
	var im := Draw.make(16, 16)
	for x in range(16):
		var top: int = x if right else 15 - x
		for y in range(top, 16):
			if y <= top + 2:
				_grass(im, x, y)
			else:
				_stone(im, x, y)
	return im


## Inner corner: solid stone with moss along two edges and a small rounded
## transparent notch where the two neighbouring tiles meet.
static func _inner(corner: String) -> Image:
	var im := Draw.make(16, 16)
	var left: bool = corner.ends_with("l")
	var top: bool = corner.begins_with("t")
	for y in range(16):
		for x in range(16):
			var ex: int = x if left else 15 - x
			var ey: int = y if top else 15 - y
			if ex + ey < 2:
				continue  # rounded notch, see-through
			if ey < 3 or ex < 3:
				_grass(im, x, y)
			else:
				_stone(im, x, y)
	return im


## Outer corner: square with one rounded grassy edge corner. flip = right side.
static func _outer(flip: bool) -> Image:
	var im := Draw.make(16, 16)
	for y in range(16):
		for x in range(16):
			var ex: int = 15 - x if flip else x
			if ex < 4 and y < 4 and (4 - ex) * (4 - ex) + (4 - y) * (4 - y) > 20:
				continue
			var edge: bool = y < 3 or (ex < 3 and y < 8)
			if edge:
				_grass(im, x, y)
			else:
				_stone(im, x, y)
	return im
## End piece: grass-capped stone with one rounded vertical side.
static func _cap(kind: String) -> Image:
	var im := Draw.make(16, 16)
	var round_left: bool = kind != "right"
	var round_right: bool = kind != "left"
	for y in range(16):
		for x in range(16):
			var ok := true
			if round_left and x < 2 and y > 4:
				ok = y < 15 - (2 - x)
			if round_right and x > 13 and y > 4:
				ok = y < 15 - (x - 13)
			if not ok:
				continue
			if y < 3 or (y < 6 and Draw.noise(x, y, SEED + 2) > 0.6):
				_grass(im, x, y)
			else:
				_stone(im, x, y)
	return im


## Stackable column piece: narrow shaft with a wider lip on top/base.
static func _column(part: String) -> Image:
	var im := Draw.make(16, 16)
	var x0 := 4
	var w := 8
	if part != "mid":
		x0 = 2
		w = 12
	for y in range(16):
		for x in range(x0, x0 + w):
			_stone(im, x, y)
		# vertical highlight + shadow lines give the shaft roundness
		Draw.dot(im, x0 + 1, y, Ruins.LIGHT)
		Draw.dot(im, x0 + w - 2, y, Ruins.SHADOW)
	if part == "top":
		for x in range(16):
			_grass(im, x, 0)
			if Draw.noise(x, 1, SEED + 3) > 0.5:
				_grass(im, x, 1)
	if part == "base":
		for x in range(2, 14):
			Draw.dot(im, x, 15, Ruins.INK)
	return im


## Thin one-way grass ledge, 16x8.
static func _thin() -> Image:
	var im := Draw.make(16, 8)
	for y in range(8):
		for x in range(16):
			if y < 3:
				_grass(im, x, y)
			elif y < 6:
				_stone(im, x, y)
			elif Draw.noise(x, y, SEED + 4) > 0.45:
				Draw.dot(im, x, y, Ruins.SHADOW)
	return im


## 32x32 stone archway with a real hole in the middle.
static func _arch() -> Image:
	var im := Draw.make(32, 32)
	for y in range(32):
		for x in range(32):
			# hole: rectangle with a rounded top (semicircle r=8 centred 16,14)
			var in_hole := false
			if x >= 8 and x < 24 and y >= 14:
				in_hole = true
			var dx: float = x + 0.5 - 16.0
			var dy: float = y + 0.5 - 14.0
			if dy <= 0.0 and dx * dx + dy * dy < 64.0:
				in_hole = true
			if in_hole:
				continue
			if y < 3:
				_grass(im, x, y)
			else:
				_stone(im, x, y)
	# brick seams
	for y in range(6, 32, 6):
		for x in range(32):
			if im.get_pixel(x, y).a > 0.0:
				Draw.dot(im, x, y, Ruins.SHADOW)
	return im


## Floating island: moss top, dirt band, tapered rocky bottom. boulder = wide.
static func _island(w: int, h: int, boulder: bool) -> Image:
	var im := Draw.make(w, h)
	var cx: float = w / 2.0
	for y in range(h):
		# width shrinks towards a point at the bottom
		var t: float = float(y) / float(h - 1)
		var half: float = (w / 2.0) * (1.0 - t * t * 0.92)
		for x in range(w):
			if abs(x + 0.5 - cx) > half:
				continue
			if y < 3:
				_grass(im, x, y)
			elif y < 7:
				Draw.dot(im, x, y, DIRT if Draw.noise(x, y, SEED + 5) > 0.25 else Ruins.SHADOW)
			else:
				_stone(im, x, y)
	if boulder:
		Draw.ellipse(im, cx, 2.0, 4.0, 3.0, Ruins.STONE)
		Draw.ellipse(im, cx - 1.0, 1.0, 2.0, 1.0, Ruins.LIGHT)
	Draw.outline(im, Ruins.INK)
	return im


# ---------- decorations (see-through backgrounds) ----------
static func _bush() -> Image:
	var im := Draw.make(16, 16)
	Draw.ellipse(im, 8, 11, 6.5, 4.5, Ruins.MOSS_D)
	Draw.ellipse(im, 6, 9, 4.0, 3.0, Ruins.MOSS)
	Draw.ellipse(im, 10, 8, 3.5, 2.5, Ruins.MOSS_L)
	Draw.outline(im, Ruins.INK)
	return im


static func _fern() -> Image:
	var im := Draw.make(16, 16)
	# three arching fronds from one root, leaflets stepping outward
	for f in [[-1, 6], [0, 8], [1, 6]]:
		var dir: int = f[0]
		var hgt: int = f[1]
		for y in range(hgt):
			var x: int = 8 + dir * (y * y) / 8
			Draw.dot(im, x, 15 - y, Ruins.MOSS_D)
			if y > 1 and y % 2 == 0:
				Draw.dot(im, x - 1, 15 - y, Ruins.MOSS)
				Draw.dot(im, x + 1, 15 - y, Ruins.MOSS_L)
	return im


static func _tuft() -> Image:
	var im := Draw.make(16, 16)
	for i in range(5):
		var bx: int = 3 + i * 2
		var hgt: int = 4 + int(Draw.noise(i, 0, SEED + 6) * 5.0)
		for y in range(hgt):
			Draw.dot(im, bx + (1 if y > hgt - 3 and i % 2 == 0 else 0), 15 - y,
				Ruins.MOSS_L if y > hgt - 3 else Ruins.MOSS)
	return im


static func _mushrooms() -> Image:
	var im := Draw.make(16, 16)
	for m in [[5, 10, 4], [11, 12, 3]]:
		Draw.rect(im, m[0], m[1], 2, 15 - m[1], Ruins.LIGHT)
		Draw.ellipse(im, m[0] + 1, m[1], m[2], 2.5, Ruins.PINK)
		Draw.dot(im, m[0], m[1] - 1, Ruins.GOLD)
	Draw.outline(im, Ruins.INK)
	return im


static func _branch() -> Image:
	var im := Draw.make(16, 16)
	for y in range(16):
		Draw.dot(im, 7 + y / 6, 15 - y, Ruins.SHADOW)
	for t in range(6):
		Draw.dot(im, 8 + t, 9 - t / 2, Ruins.SHADOW)
		Draw.dot(im, 6 - t / 2, 5 + t / 3, Ruins.SHADOW)
	return im


static func _banner() -> Image:
	var im := Draw.make(16, 32)
	Draw.rect(im, 2, 0, 12, 2, Ruins.SHADOW)
	for y in range(2, 28):
		var w: int = 10 if y < 24 else 10 - (y - 23)
		Draw.rect(im, 3 + (10 - w) / 2, y, w, 1, RED)
	Draw.rect(im, 5, 6, 6, 2, Ruins.GOLD)
	Draw.outline(im, Ruins.INK)
	return im


static func _pot() -> Image:
	var im := Draw.make(16, 16)
	Draw.rect(im, 5, 10, 6, 5, DIRT)
	Draw.rect(im, 4, 9, 8, 2, Ruins.SHADOW)
	Draw.ellipse(im, 8, 6, 4.0, 3.5, Ruins.MOSS)
	Draw.ellipse(im, 7, 4, 2.0, 2.0, Ruins.MOSS_L)
	Draw.outline(im, Ruins.INK)
	return im


static func _ivy() -> Image:
	var im := Draw.make(16, 32)
	for y in range(32):
		var x: int = 8 + int(sin(y * 0.6) * 2.0)
		Draw.dot(im, x, y, Ruins.MOSS_D)
		if y % 3 == 0:
			Draw.dot(im, x - 2, y, Ruins.MOSS)
			Draw.dot(im, x + 2, y + 1, Ruins.MOSS_L)
	return im


static func _post() -> Image:
	var im := Draw.make(16, 32)
	Draw.rect(im, 7, 6, 2, 26, Ruins.SHADOW)
	Draw.rect(im, 5, 2, 6, 7, Ruins.STONE)
	Draw.rect(im, 6, 3, 4, 5, Ruins.SKY)  # unlit glass
	Draw.rect(im, 4, 1, 8, 1, Ruins.INK)
	Draw.rect(im, 5, 30, 6, 2, Ruins.INK)
	return im
