extends RefCounted
## Mossbound Ruins: original 16px platformer pieces, drawn with a shared palette.
const Draw = preload("res://tools/draw.gd")
const INK := Color("263b3c")
const SHADOW := Color("40565a")
const STONE := Color("687979")
const LIGHT := Color("93a39a")
const MOSS_D := Color("547342")
const MOSS := Color("83a650")
const MOSS_L := Color("b7ca6d")
const GOLD := Color("ddb778")
const PINK := Color("d8938f")
const SKY := Color("90c9c0")


static func build() -> Dictionary:
	var art := {
		"tile_stone": _stone_tile(false),
		"tile_dark_stone": _stone_tile(true),
		"ground_left": _ground("left"),
		"ground_middle": _ground("middle"),
		"ground_right": _ground("right"),
		"ground_single": _ground("single"),
		"platform_left": _platform("left"),
		"platform_middle": _platform("middle"),
		"platform_right": _platform("right"),
		"platform_single": _platform("single"),
		"decor_pillar_base": _pillar("base"),
		"decor_pillar_middle": _pillar("middle"),
		"decor_pillar_top": _pillar("top"),
		"decor_broken_pillar": _pillar("broken"),
		"decor_fern": _plant("fern"),
		"decor_flowers": _plant("flowers"),
		"decor_mushrooms": _plant("mushrooms"),
		"decor_vine": _plant("vine"),
		"decor_rubble": _rubble(),
		"decor_lantern": _lantern(),
		"decor_crystal": _crystal(),
	}
	return art


static func _stone_tile(dark: bool) -> Image:
	var im := Draw.make(16, 16)
	im.fill(SHADOW if dark else STONE)
	var mortar: Color = INK if dark else SHADOW
	var glint: Color = STONE if dark else LIGHT
	# Seamless brick layout: horizontal mortar at y=0 and y=8 (the y=0 line
	# merges with the row above when tiled), and NO vertical joint on column 0
	# or 15, so the left/right wrap is plain stone next to plain stone.
	for y in [0, 8]:
		Draw.rect(im, 0, y, 16, 1, mortar)
	for x in [3, 11]:
		Draw.rect(im, x, 1, 1, 7, mortar)
	# bottom-row joints at 5 and 13 keep every brick 8 px wide, including the
	# brick that wraps across the tile edge (13..15 + 0..4)
	for x in [5, 13]:
		Draw.rect(im, x, 9, 1, 7, mortar)
	for p in [Vector2i(4, 2), Vector2i(12, 2), Vector2i(8, 10), Vector2i(1, 10)]:
		Draw.rect(im, p.x, p.y, 2, 1, glint)
	return im


static func _ground(part: String) -> Image:
	var im := Draw.make(16, 16)
	var left: bool = part == "left" or part == "single"
	var right: bool = part == "right" or part == "single"
	var x0: int = 1 if left else 0
	var x1: int = 15 if right else 16
	Draw.rect(im, x0, 4, x1 - x0, 12, SHADOW)
	Draw.rect(im, x0, 5, x1 - x0, 5, STONE)
	Draw.rect(im, x0, 10, x1 - x0, 1, INK)
	for x in range(x0, x1):
		var y: int = 2 + int(Draw.noise(x % 8, 0, 7) > 0.65)
		Draw.rect(im, x, y, 1, 3, MOSS)
		if x % 4 == 0:
			Draw.dot(im, x, y, MOSS_L)
	Draw.rect(im, x0, 5, x1 - x0, 1, MOSS_D)
	for x in [4, 12]:
		if x >= x0 and x < x1:
			Draw.rect(im, x, 6, 1, 4, INK)
	for x in [0, 8]:
		if x >= x0 and x < x1:
			Draw.rect(im, x, 11, 1, 5, INK)
	Draw.rect(im, 2, 7, 2, 1, LIGHT)
	Draw.rect(im, 10, 12, 2, 1, STONE)
	if left:
		Draw.rect(im, 0, 5, 1, 11, INK)
	if right:
		Draw.rect(im, 15, 5, 1, 11, INK)
	return im


static func _platform(part: String) -> Image:
	var im := _ground(part)
	# Floating platforms have a cut-out underside; each piece remains 16x16.
	Draw.rect(im, 0, 12, 16, 4, Color(0, 0, 0, 0))
	Draw.rect(im, 0, 11, 16, 1, INK)
	if part == "left" or part == "single":
		Draw.rect(im, 0, 10, 2, 2, Color(0, 0, 0, 0))
	if part == "right" or part == "single":
		Draw.rect(im, 14, 10, 2, 2, Color(0, 0, 0, 0))
	return im


static func _pillar(part: String) -> Image:
	var im := Draw.make(16, 16)
	Draw.rect(im, 5, 0, 6, 16, SHADOW)
	Draw.rect(im, 6, 0, 4, 16, STONE)
	Draw.rect(im, 7, 0, 1, 16, LIGHT)
	if part == "top":
		Draw.rect(im, 3, 2, 10, 3, INK)
		Draw.rect(im, 4, 2, 8, 2, LIGHT)
		Draw.rect(im, 4, 5, 8, 2, STONE)
	elif part == "base":
		Draw.rect(im, 4, 11, 8, 2, STONE)
		Draw.rect(im, 3, 13, 10, 2, LIGHT)
		Draw.rect(im, 3, 15, 10, 1, INK)
	elif part == "broken":
		Draw.rect(im, 0, 0, 16, 5, Color(0, 0, 0, 0))
		Draw.rect(im, 5, 5, 2, 2, SHADOW)
		Draw.rect(im, 8, 4, 2, 2, LIGHT)
		Draw.rect(im, 6, 10, 3, 1, INK)
	return im


static func _plant(kind: String) -> Image:
	var im := Draw.make(16, 16)
	if kind == "vine":
		for y in range(15):
			var x: int = 7 + int(y / 5) % 2
			Draw.dot(im, x, y, MOSS_D)
			if y % 4 == 2:
				Draw.rect(im, x - 3, y - 1, 3, 2, MOSS)
				Draw.rect(im, x + 1, y + 1, 3, 2, MOSS_L)
	elif kind == "mushrooms":
		for p in [Vector2i(4, 9), Vector2i(10, 7)]:
			Draw.rect(im, p.x, p.y, 2, 5, GOLD)
			Draw.rect(im, p.x - 2, p.y - 2, 6, 3, PINK)
			Draw.dot(im, p.x, p.y - 2, LIGHT)
	elif kind == "flowers":
		for p in [Vector2i(4, 6), Vector2i(8, 4), Vector2i(12, 8)]:
			Draw.rect(im, p.x, p.y, 1, 9, MOSS_D)
			Draw.rect(im, p.x - 1, p.y - 1, 3, 3, PINK)
			Draw.dot(im, p.x, p.y, GOLD)
	else:
		Draw.rect(im, 7, 4, 2, 11, MOSS_D)
		for y in [5, 8, 11]:
			Draw.rect(im, 4, y, 3, 2, MOSS)
			Draw.rect(im, 9, y - 1, 3, 2, MOSS_L)
	return im


static func _rubble() -> Image:
	var im := Draw.make(16, 16)
	Draw.rect(im, 2, 11, 12, 3, INK)
	Draw.rect(im, 3, 8, 5, 5, STONE)
	Draw.rect(im, 8, 10, 5, 3, SHADOW)
	Draw.rect(im, 4, 8, 3, 1, LIGHT)
	Draw.rect(im, 9, 10, 2, 1, MOSS)
	return im


static func _lantern() -> Image:
	var im := Draw.make(16, 16)
	Draw.rect(im, 6, 2, 4, 2, INK)
	Draw.rect(im, 4, 4, 8, 9, INK)
	Draw.rect(im, 5, 5, 6, 7, GOLD)
	Draw.rect(im, 7, 6, 2, 5, LIGHT)
	Draw.rect(im, 3, 13, 10, 1, SHADOW)
	return im


static func _crystal() -> Image:
	var im := Draw.make(16, 16)
	Draw.rect(im, 4, 7, 8, 7, SHADOW)
	Draw.rect(im, 5, 5, 6, 8, SKY)
	Draw.rect(im, 6, 3, 4, 2, SKY)
	Draw.rect(im, 7, 2, 2, 1, LIGHT)
	Draw.rect(im, 6, 6, 1, 5, LIGHT)
	return im
