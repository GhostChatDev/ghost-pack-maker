extends RefCounted
## Phase 5 "The Painted Ruins": soft painted background layers + tree pieces.
## Everything seeded (seed 77), everything original: our palette, our tree.
## Layers are 640x360 like the pixel ones; far layers are dark and misty,
## the near layer carries one huge gnarled tree with a light gap behind it.
const Draw = preload("res://tools/draw.gd")
const Paint = preload("res://tools/paint.gd")

const W := 640
const H := 360
const GROUND := 300 # painted ground band starts here
const SEED := 77
## Same pack palette: navy sky, teal stone, moss greens, amber light, cyan mist.
const SKY_TOP := Color("101828")
const SKY_BOT := Color("1a2436")
const STONE := Color("3d5a80")
const STONE_L := Color("778da9")
const MOSS := Color("527a58")
const MOSS_D := Color("2a4d3e")
const BARK := Color("8a6f32")
const BARK_D := Color("4a3912")
const BARK_L := Color("c9a84c")
const MIST := Color("8ecae6")


static func build() -> Dictionary:
	var out: Dictionary = {}
	out["paint_far"] = _far()
	out["paint_mid"] = _mid()
	out["paint_near"] = _near()
	out["paint_fore"] = _fore()
	out["paint_tree_big"] = _tree()
	out["paint_tree_small"] = _sapling()
	out["paint_bush"] = _bush()
	out["paint_root_arch"] = _root()
	out["paint_glow_patch"] = _glow()
	return out


## Scroll factors for painted.json: same depth story as layers.json.
static func factors() -> Dictionary:
	return {"paint_far": 0.1, "paint_mid": 0.3, "paint_near": 0.6, "paint_fore": 1.15}


static func _sky() -> Image:
	var im := Draw.make(W, H)
	Paint.grad(im, 0, 0, W, H, SKY_TOP, SKY_BOT)
	return im


static func _far() -> Image:
	var im := _sky()
	# distant ruin silhouettes, dark and blue, softened by mist
	for i in range(7):
		var bx := Draw.noise(i, 11, SEED) * W
		var bw := 20.0 + 40.0 * Draw.noise(i, 12, SEED)
		var bh := 60.0 + 120.0 * Draw.noise(i, 13, SEED)
		var c := SKY_BOT.lerp(STONE, 0.35)
		Paint.grad(im, int(bx), int(GROUND - bh), int(bw), int(bh), c.lerp(SKY_TOP, 0.4), c)
	var fog := MIST
	fog.a = 0.22
	Paint.mist(im, int(GROUND - 40), fog)
	# painted ground haze
	Paint.grad(im, 0, GROUND, W, H - GROUND, SKY_BOT.lerp(MOSS_D, 0.3), SKY_TOP)
	return im


static func _mid() -> Image:
	var im := Draw.make(W, H) # transparent: far layer shows through
	var cols: Array = [MOSS_D.lerp(SKY_BOT, 0.45), MOSS_D.lerp(STONE, 0.3)]
	for i in range(6):
		var tx := 40.0 + Draw.noise(i, 21, SEED) * (W - 80.0)
		var th := 120.0 + 90.0 * Draw.noise(i, 22, SEED)
		var trunk := MOSS_D.lerp(SKY_TOP, 0.35)
		Paint.stroke(im, Vector2(tx, GROUND + 10), Vector2(tx + 14, GROUND - th * 0.5), Vector2(tx + 4, GROUND - th), 14.0, 5.0, trunk, trunk.lerp(SKY_TOP, 0.5))
		Paint.blob(im, tx + 4, GROUND - th - 8, 34.0 + 18.0 * Draw.noise(i, 23, SEED), cols, SEED + i)
	var fog := MIST
	fog.a = 0.14
	Paint.mist(im, GROUND - 20, fog)
	return im


static func _near() -> Image:
	var im := Draw.make(W, H)
	# the light gap behind the great tree: warm glow, cyan mist rim
	var glow := Color("ffd166")
	glow.a = 0.18
	Paint.soft_circle(im, 470, GROUND - 110, 90.0, glow)
	var rim := MIST
	rim.a = 0.10
	Paint.soft_circle(im, 470, GROUND - 110, 130.0, rim)
	# one huge gnarled anchor tree, left third, canopy out of frame
	var big := _tree()
	im.blend_rect(big, Rect2i(0, 0, big.get_width(), big.get_height()), Vector2i(-40, GROUND - 260 + 8))
	# a couple of mid-size painted trees on the right
	for i in range(2):
		var small := _sapling()
		im.blend_rect(small, Rect2i(0, 0, small.get_width(), small.get_height()), Vector2i(430 + i * 130, GROUND - 150))
	# painted ground: moss gradient with warm dappled pools
	Paint.grad(im, 0, GROUND, W, H - GROUND, MOSS, MOSS_D)
	Paint.dapple(im, GROUND + 4, H - 8, SEED + 5)
	# soft bushes along the ground line
	for i in range(5):
		var bx := Draw.noise(i, 31, SEED) * W
		Paint.blob(im, bx, GROUND + 2, 14.0 + 10.0 * Draw.noise(i, 32, SEED), [MOSS, MOSS_D, MOSS.lerp(BARK_L, 0.2)], SEED + 40 + i)
	return im


static func _fore() -> Image:
	var im := Draw.make(W, 80)
	# dark silhouette bushes + one curving root, painted soft edges
	for i in range(6):
		var bx := Draw.noise(i, 41, SEED) * W
		var c := MOSS_D.lerp(SKY_TOP, 0.55)
		Paint.blob(im, bx, 70, 22.0 + 16.0 * Draw.noise(i, 42, SEED), [c, c.lerp(MOSS, 0.25)], SEED + 60 + i)
	Paint.stroke(im, Vector2(60, 84), Vector2(200, 30), Vector2(340, 78), 16.0, 7.0, BARK_D, BARK_D.lerp(SKY_TOP, 0.5))
	return im


## The great tree piece on its own canvas (320x280), transparent, ground at y 272.
static func _tree() -> Image:
	var im := Draw.make(320, 280)
	var base := Vector2(150, 272)
	# roots spreading wide
	Paint.stroke(im, base, Vector2(70, 250), Vector2(10, 274), 26.0, 6.0, BARK, BARK_D)
	Paint.stroke(im, base, Vector2(230, 252), Vector2(308, 274), 24.0, 5.0, BARK, BARK_D)
	Paint.stroke(im, base, Vector2(190, 262), Vector2(250, 276), 14.0, 4.0, BARK.lerp(BARK_D, 0.3), BARK_D)
	# gnarled trunk: two strokes twist upward
	Paint.stroke(im, base + Vector2(0, -6), Vector2(120, 170), Vector2(150, 70), 52.0, 26.0, BARK, BARK_D)
	Paint.stroke(im, Vector2(150, 90), Vector2(190, 40), Vector2(260, 10), 24.0, 8.0, BARK, BARK_D)
	Paint.stroke(im, Vector2(146, 80), Vector2(90, 30), Vector2(30, 6), 20.0, 6.0, BARK, BARK_D)
	# warm rim light on the trunk's right edge
	var lit := BARK_L
	lit.a = 0.5
	Paint.stroke(im, Vector2(166, 250), Vector2(146, 160), Vector2(166, 80), 8.0, 4.0, lit, lit)
	# canopy blobs, mostly above the frame like the reference feel
	Paint.blob(im, 150, 18, 60.0, [MOSS_D, MOSS, MOSS_D.lerp(BARK_L, 0.15)], SEED + 90)
	Paint.blob(im, 40, 10, 44.0, [MOSS_D, MOSS_D.lerp(SKY_TOP, 0.3)], SEED + 91)
	Paint.blob(im, 264, 14, 46.0, [MOSS_D, MOSS], SEED + 92)
	return im


static func _sapling() -> Image:
	var im := Draw.make(96, 150)
	Paint.stroke(im, Vector2(48, 146), Vector2(40, 90), Vector2(52, 40), 12.0, 4.0, BARK, BARK_D)
	Paint.stroke(im, Vector2(50, 60), Vector2(70, 40), Vector2(88, 24), 6.0, 2.0, BARK, BARK_D)
	Paint.blob(im, 52, 26, 26.0, [MOSS, MOSS_D], SEED + 100)
	Paint.blob(im, 84, 18, 14.0, [MOSS_D, MOSS], SEED + 101)
	return im


static func _bush() -> Image:
	var im := Draw.make(64, 48)
	Paint.blob(im, 32, 32, 20.0, [MOSS, MOSS_D, MOSS.lerp(BARK_L, 0.15)], SEED + 110)
	return im


static func _root() -> Image:
	var im := Draw.make(128, 48)
	Paint.stroke(im, Vector2(6, 46), Vector2(64, 2), Vector2(122, 46), 14.0, 8.0, BARK, BARK_D)
	return im


static func _glow() -> Image:
	var im := Draw.make(64, 32)
	var warm := Color("ffd166")
	warm.a = 0.4
	Paint.soft_circle(im, 32, 20, 24.0, warm)
	Paint.dapple(im, 8, 28, SEED + 120)
	return im
