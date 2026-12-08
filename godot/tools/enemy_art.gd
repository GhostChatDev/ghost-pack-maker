extends RefCounted
## Original ruins enemies: a moss sentry, a cinder wisp, and a stone bruiser.
## Each has 32x32 frames facing right, including readable attack wind-up and recovery.
const Draw = preload("res://tools/draw.gd")
const INK := Color("141c26")
const STONE := Color("303c49")
const LIGHT := Color("9babad")
const MOSS := Color("66404b")
const EMBER := Color("e5b46c")
const FIRE := Color("8c4755")
const BLADE := Color("dce7d2")


static func build() -> Dictionary:
	var result := {}
	for enemy in ["sentry", "wisp", "bruiser"]:
		for action in ["idle", "run", "attack"]:
			for frame in range(4):
				result["enemy_%s_%s_%02d" % [enemy, action, frame + 1]] = _frame(enemy, action, frame)
		result["enemy_%s_hurt_01" % enemy] = _frame(enemy, "hurt", 0)
		for frame in range(4):
			result["enemy_%s_death_%02d" % [enemy, frame + 1]] = _death_frame(enemy, frame)
	return result


## Death: crumbles over 4 frames. Body shrinks and sinks; debris spreads; the
## glow (lens/core/ember) fades out last so the kill reads clearly.
static func _death_frame(enemy: String, frame: int) -> Image:
	var im := Draw.make(32, 32)
	var sink: int = frame * 3
	var w: int = maxi(14 - frame * 3, 2)
	var h: int = maxi(10 - frame * 2, 1)
	var top := 14 + sink
	Draw.rect(im, 16 - w / 2, top, w, h, INK)
	Draw.rect(im, 17 - w / 2, top + 1, maxi(w - 2, 1), maxi(h - 2, 1), STONE)
	var core := EMBER if enemy != "wisp" else FIRE
	if frame < 3:
		Draw.rect(im, 15, top + 2, 2, 2, core)
	# debris: same positions every run, spread further each frame
	for k in range(4 + frame * 2):
		var dx := int(Draw.noise(k, frame, 7) * 26.0) + 3
		var dy := 27 - int(Draw.noise(k, frame, 13) * float(frame + 1) * 3.0)
		Draw.rect(im, dx, mini(dy, 30), 2, 2, STONE if k % 3 else MOSS)
	if frame >= 2:
		for k in range(frame):
			Draw.dot(im, 10 + k * 5, 31, INK)
	return im


static func _frame(enemy: String, action: String, frame: int) -> Image:
	var im := Draw.make(32, 32)
	var bob := 0
	if action == "idle":
		bob = [0, -1, -1, 0][frame]
	elif action == "run":
		bob = [0, -1, 0, -1][frame]
	elif action == "attack":
		bob = [0, -1, 1, 0][frame]
	if enemy == "sentry":
		_sentry(im, action, frame, bob)
	elif enemy == "wisp":
		_wisp(im, action, frame, bob)
	else:
		_bruiser(im, action, frame, bob)
	if action == "hurt":
		Draw.rect(im, 12, 9 + bob, 3, 2, EMBER)
	return im


static func _sentry(im: Image, action: String, frame: int, bob: int) -> void:
	var stride: int = [1, -2, -1, 2][frame] if action == "run" else 0
	Draw.rect(im, 9 + stride, 24 + bob, 4, 5, INK)
	Draw.rect(im, 16 - stride, 24 + bob, 4, 5, INK)
	Draw.rect(im, 8, 13 + bob, 13, 12, INK)
	Draw.rect(im, 9, 14 + bob, 11, 8, STONE)
	Draw.rect(im, 10, 20 + bob, 4, 4, MOSS)
	Draw.rect(im, 15, 17 + bob, 3, 6, LIGHT)
	# A broken stone crown and single amber lens, not a human helmet.
	Draw.rect(im, 9, 6 + bob, 11, 8, INK)
	Draw.rect(im, 10, 7 + bob, 9, 6, STONE)
	Draw.rect(im, 10, 4 + bob, 3, 3, MOSS)
	Draw.rect(im, 16, 3 + bob, 3, 4, MOSS)
	Draw.rect(im, 16, 9 + bob, 3, 2, EMBER)
	var hand := Vector2i(20, 17 + bob)
	var tip := Vector2i(27, 7 + bob)
	if action == "attack":
		tip = [Vector2i(18, 2), Vector2i(27, 5), Vector2i(31, 17), Vector2i(28, 23)][frame] + Vector2i(0, bob)
	_line(im, hand, tip, LIGHT)
	Draw.rect(im, tip.x - 1, tip.y - 1, 2, 2, BLADE)


static func _wisp(im: Image, action: String, frame: int, bob: int) -> void:
	# A floating coal core with three orbiting shards.
	Draw.ellipse(im, 15, 16 + bob, 7, 8, INK)
	Draw.ellipse(im, 15, 16 + bob, 5, 6, FIRE)
	Draw.ellipse(im, 16, 15 + bob, 3, 4, EMBER)
	Draw.rect(im, 16, 14 + bob, 2, 2, INK)
	var orbit := frame if action != "hurt" else 0
	for i in range(3):
		var points := [Vector2i(7, 10), Vector2i(21, 7), Vector2i(23, 20), Vector2i(8, 23)]
		var p: Vector2i = points[(orbit + i) % points.size()] + Vector2i(0, bob)
		Draw.rect(im, p.x, p.y, 3, 3, STONE)
		Draw.dot(im, p.x + 1, p.y, LIGHT)
	if action == "attack":
		var reach: int = [19, 23, 28, 22][frame]
		Draw.rect(im, reach, 15 + bob, 3, 2, EMBER)
		Draw.dot(im, reach + 2, 14 + bob, FIRE)


static func _bruiser(im: Image, action: String, frame: int, bob: int) -> void:
	var stride: int = [1, -1, -1, 1][frame] if action == "run" else 0
	Draw.rect(im, 7 + stride, 24 + bob, 6, 5, INK)
	Draw.rect(im, 18 - stride, 24 + bob, 6, 5, INK)
	Draw.rect(im, 6, 13 + bob, 20, 12, INK)
	Draw.rect(im, 7, 14 + bob, 18, 9, STONE)
	Draw.rect(im, 8, 14 + bob, 6, 3, LIGHT)
	Draw.rect(im, 18, 19 + bob, 5, 4, MOSS)
	Draw.rect(im, 10, 6 + bob, 12, 9, INK)
	Draw.rect(im, 11, 7 + bob, 10, 7, STONE)
	Draw.rect(im, 17, 10 + bob, 3, 2, EMBER)
	Draw.rect(im, 10, 5 + bob, 3, 2, MOSS)
	var fist_x := 24
	var fist_y := 17 + bob
	if action == "attack":
		fist_x = [21, 24, 28, 24][frame]
		fist_y = [11, 13, 16, 20][frame] + bob
	Draw.rect(im, fist_x - 2, fist_y, 5, 5, INK)
	Draw.rect(im, fist_x - 1, fist_y + 1, 3, 3, LIGHT)


static func _line(im: Image, start: Vector2i, end: Vector2i, color: Color) -> void:
	var delta := end - start
	var steps: int = maxi(absi(delta.x), absi(delta.y))
	for i in range(steps + 1):
		var t := float(i) / float(maxi(steps, 1))
		Draw.dot(im, roundi(start.x + delta.x * t), roundi(start.y + delta.y * t), color)
