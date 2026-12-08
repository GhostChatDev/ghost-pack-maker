extends RefCounted
## Phase 1 "Feel" effects: slash arcs, hit sparks, dust puffs and damage digits.
## All original, drawn by code, alpha is only 0 or 1 (pack QA rule).
const Draw = preload("res://tools/draw.gd")
const SLASH := Color("dce7d2")
const SLASH_HOT := Color("fff6d8")
const SPARK := Color("e5b46c")
const SPARK_HOT := Color("ffd166")
const DUST := Color("9babad")
const DUST_DARK := Color("5c6b73")
const DIGIT_INK := Color("141c26")
const DIGIT_FILL := Color("ffd166")

## 3 slash frames (24x24): a crescent that sweeps and thins out.
static func build() -> Dictionary:
	var out := {}
	for f in range(3):
		out["fx_slash_%02d" % (f + 1)] = _slash(f)
	for f in range(3):
		out["fx_spark_%02d" % (f + 1)] = _spark(f)
	for f in range(4):
		out["fx_dust_%02d" % (f + 1)] = _dust(f)
	for d in range(10):
		out["fx_digit_%d" % d] = _digit(d)
	return out


static func _slash(f: int) -> Image:
	var im := Draw.make(24, 24)
	var r := 9.0 + float(f)
	var thick := 3.0 - float(f)
	for y in range(24):
		for x in range(24):
			var dx := float(x) - 4.0
			var dy := float(y) - 12.0
			var dist := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			# crescent opens to the right; sweep moves down each frame
			if absf(dist - r) <= thick * 0.5 and ang > -1.1 + float(f) * 0.35 and ang < 1.1 + float(f) * 0.35:
				var hot: bool = absf(dist - r) < 0.8 and f < 2
				Draw.dot(im, x, y, SLASH_HOT if hot else SLASH)
	return im


static func _spark(f: int) -> Image:
	var im := Draw.make(16, 16)
	var n := 6 - f * 2
	var reach := 2.0 + float(f) * 3.0
	for i in range(n):
		var ang := float(i) * TAU / float(n) + float(f) * 0.4
		var x := 8 + roundi(cos(ang) * reach)
		var y := 8 + roundi(sin(ang) * reach)
		Draw.rect(im, x - 1, y - 1, 2, 2, SPARK_HOT if f == 0 else SPARK)
	if f == 0:
		Draw.rect(im, 6, 6, 4, 4, SLASH_HOT)
	elif f == 1:
		Draw.rect(im, 7, 7, 2, 2, SPARK_HOT)
	return im


static func _dust(f: int) -> Image:
	var im := Draw.make(16, 12)
	# three puffs that rise, spread and shrink; last frame is 2 stray dots
	var puffs := [Vector2(4, 8), Vector2(8, 6), Vector2(12, 8)]
	for i in range(puffs.size()):
		var p: Vector2 = puffs[i]
		var r := 3.0 - float(f) * 0.8
		if r < 0.6:
			Draw.dot(im, roundi(p.x + float(f) - 1.5), roundi(p.y - float(f) * 1.5), DUST_DARK)
		else:
			var cx: float = p.x + (float(i) - 1.0) * float(f)
			var cy: float = p.y - float(f) * 1.2
			Draw.ellipse(im, cx, cy, r, r * 0.7, DUST if (i + f) % 2 else DUST_DARK)
	return im


## 3x5 pixel digits with a 1px ink outline, 5x7 total.
static func _digit(d: int) -> Image:
	var rows: Array = [
		["111", "101", "101", "101", "111"], # 0
		["010", "110", "010", "010", "111"], # 1
		["111", "001", "111", "100", "111"], # 2
		["111", "001", "111", "001", "111"], # 3
		["101", "101", "111", "001", "001"], # 4
		["111", "100", "111", "001", "111"], # 5
		["111", "100", "111", "101", "111"], # 6
		["111", "001", "010", "010", "010"], # 7
		["111", "101", "111", "101", "111"], # 8
		["111", "101", "111", "001", "111"], # 9
	]
	var im := Draw.make(5, 7)
	for y in range(5):
		for x in range(3):
			if rows[d][y][x] == "1":
				Draw.dot(im, x + 1, y + 1, DIGIT_FILL)
	Draw.outline(im, DIGIT_INK)
	return im
