extends RefCounted
## "Tidepool Town" art, drawn in code. Original shapes, 8 colours, 16 px grid.
## Returns {name: Image}. Animation frames are named group_01, group_02, ...
const Draw = preload("res://tools/draw.gd")

const OUT := Color("12353b")    # dark teal outline
const SAND := Color("e8c98a")
const SAND_D := Color("c9a066")
const TEAL := Color("2a9d8f")
const TEAL_D := Color("1d6f6a")
const FOAM := Color("e9f5ee")
const SHELL := Color("f2a58e")
const GOLD := Color("f4c542")
const WOOD := Color("8a5a3b")
const WOOD_D := Color("5e3b26")

const T := 16


static func build() -> Dictionary:
	var out := {}
	out["tile_sand"] = _tile(SAND, SAND_D, 11, 0.18)
	out["tile_water"] = _tile(TEAL, TEAL_D, 23, 0.22)
	out["tile_stone"] = _tile(Color("7d8a8c"), Color("5d6a6c"), 5, 0.30)
	for i in range(4):
		out["crab_walk_%02d" % (i + 1)] = _crab(i)
	out["crab_idle_01"] = _crab(0)
	for i in range(4):
		out["coin_spin_%02d" % (i + 1)] = _coin(i)
	out["prop_barrel_01"] = _barrel()
	out["prop_shell_01"] = _shell()
	out["prop_chest_01"] = _chest()
	return out


## Seamless: noise is sampled with wrap-around coordinates, so left edge meets right edge.
static func _tile(base: Color, dark: Color, seed_value: int, amount: float) -> Image:
	var im: Image = Draw.make(T, T)
	for y in range(T):
		for x in range(T):
			var n: float = Draw.noise(x % T, y % T, seed_value)
			im.set_pixel(x, y, dark if n < amount else base)
	return im


static func _crab(frame: int) -> Image:
	var im: Image = Draw.make(T, T)
	var bob: int = 1 if frame % 2 == 1 else 0
	Draw.ellipse(im, 8, 9.5 - bob, 5.5, 3.5, SHELL)
	Draw.rect(im, 5, 8 - bob, 6, 1, Color("f7c3b3"))
	# eyes
	Draw.rect(im, 4, 4 - bob, 2, 3, FOAM)
	Draw.rect(im, 10, 4 - bob, 2, 3, FOAM)
	Draw.dot(im, 5, 5 - bob, OUT)
	Draw.dot(im, 10, 5 - bob, OUT)
	# claws: arm + pincer with a notch, swing with the frame
	var swing: int = [0, 1, 0, -1][frame]
	Draw.rect(im, 2, 8 - bob, 3, 1, SHELL)
	Draw.rect(im, 11, 8 - bob, 3, 1, SHELL)
	Draw.rect(im, 0, 4 + swing - bob, 3, 4, SHELL)
	Draw.dot(im, 1, 4 + swing - bob, Color(0, 0, 0, 0))
	Draw.rect(im, 13, 4 - swing - bob, 3, 4, SHELL)
	Draw.dot(im, 14, 4 - swing - bob, Color(0, 0, 0, 0))
	# legs: 3 each side, 2 px long, alternate up and down
	for i in range(3):
		var up: int = 1 if (frame + i) % 2 == 0 else 0
		Draw.rect(im, 3 + i * 2, 12 + up, 1, 2, SHELL)
		Draw.rect(im, 12 - i * 2, 12 + (1 - up), 1, 2, SHELL)
	Draw.outline(im, OUT)
	return im


static func _coin(frame: int) -> Image:
	var im: Image = Draw.make(T, T)
	var widths: Array = [4.5, 3.0, 1.2, 3.0]
	Draw.ellipse(im, 8, 8, widths[frame], 4.5, GOLD)
	if frame != 2:
		Draw.rect(im, 7, 6, 1, 4, Color("fff2a8"))
	Draw.outline(im, OUT)
	return im


static func _barrel() -> Image:
	# Smaller than the 16 px cell on purpose: the packer trims the empty border.
	var im: Image = Draw.make(T, T)
	Draw.rect(im, 4, 3, 8, 11, WOOD)
	Draw.rect(im, 4, 5, 8, 1, WOOD_D)
	Draw.rect(im, 4, 10, 8, 1, WOOD_D)
	Draw.rect(im, 5, 3, 1, 11, Color("a8754f"))
	Draw.outline(im, OUT)
	return im


static func _shell() -> Image:
	var im: Image = Draw.make(T, T)
	Draw.ellipse(im, 8, 9, 4.5, 3.5, SHELL)
	for x in [6, 8, 10]:
		Draw.rect(im, x, 7, 1, 4, Color("f7c3b3"))
	Draw.outline(im, OUT)
	return im


static func _chest() -> Image:
	var im: Image = Draw.make(T, T)
	Draw.rect(im, 2, 6, 12, 8, WOOD)
	Draw.rect(im, 2, 6, 12, 3, WOOD_D)
	Draw.rect(im, 7, 8, 2, 3, GOLD)
	Draw.outline(im, OUT)
	return im
