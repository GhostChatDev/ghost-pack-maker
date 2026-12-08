extends RefCounted
## An original masked wanderer with a long katana. Every frame uses the same 32px canvas.
const Draw = preload("res://tools/draw.gd")
const INK := Color("172c32")
const CLOAK := Color("304751")
const CLOAK_LIGHT := Color("49636a")
const HAT := Color("665e4b")
const HAT_LIGHT := Color("a3996e")
const GLOW := Color("8dd9c6")
const BLADE := Color("dce7d2")
const GOLD := Color("ddb778")


static func build() -> Dictionary:
	var frames := {}
	for i in range(4):
		frames["wanderer_idle_%02d" % (i + 1)] = _frame("idle", i)
	for i in range(6):
		frames["wanderer_run_%02d" % (i + 1)] = _frame("run", i)
	for action in ["jump", "fall", "hurt"]:
		frames["wanderer_%s_01" % action] = _frame(action, 0)
	for i in range(4):
		frames["wanderer_attack_%02d" % (i + 1)] = _frame("attack", i)
	return frames


static func _frame(action: String, frame: int) -> Image:
	var im := Draw.make(32, 32)
	var bob := 0
	if action == "idle":
		bob = [0, 0, -1, 0][frame]
	elif action == "run":
		bob = [0, -1, 0, 0, -1, 0][frame]
	elif action == "jump":
		bob = -2
	elif action == "fall":
		bob = 1
	var x := 10
	var y := 5 + bob
	# Legs and boots are separate from the cloak, so the run reads at game scale.
	var front := 1
	var back := -1
	if action == "run":
		front = [2, 1, 0, -2, -1, 0][frame]
		back = -front
	elif action == "jump":
		front = 2
		back = -2
	elif action == "fall":
		front = -1
		back = 2
	Draw.rect(im, x + 3 + back, y + 19, 3, 5, INK)
	Draw.rect(im, x + 8 + front, y + 19, 3, 5, INK)
	Draw.rect(im, x + 2 + back, y + 23, 4, 2, HAT)
	Draw.rect(im, x + 8 + front, y + 23, 4, 2, HAT)
	# Stepped cloak silhouette with a contrasting scarf and a small hem.
	Draw.rect(im, x + 3, y + 9, 8, 4, INK)
	Draw.rect(im, x + 2, y + 13, 10, 6, CLOAK)
	Draw.rect(im, x + 1, y + 19, 12, 3, INK)
	Draw.rect(im, x + 2, y + 20, 4, 3, CLOAK)
	Draw.rect(im, x + 8, y + 20, 3, 3, CLOAK_LIGHT)
	Draw.rect(im, x + 3, y + 11, 8, 2, CLOAK_LIGHT)
	Draw.rect(im, x + 5, y + 13, 2, 6, INK)
	# Face, narrow glowing eyes and broad layered hat.
	Draw.rect(im, x + 4, y + 4, 7, 6, INK)
	Draw.rect(im, x + 8, y + 6, 2, 1, GLOW)
	Draw.rect(im, x + 4, y + 2, 7, 3, HAT)
	Draw.rect(im, x + 2, y + 4, 12, 1, INK)
	Draw.rect(im, x + 3, y + 3, 10, 1, HAT_LIGHT)
	Draw.rect(im, x + 2, y + 1, 3, 2, CLOAK_LIGHT)
	# Katana arc changes on each attack frame; otherwise held low and ready.
	var hand := Vector2i(x + 11, y + 14)
	Draw.rect(im, hand.x - 1, hand.y - 1, 3, 3, GOLD)
	var tip := Vector2i(30, y + 20)
	if action == "attack":
		var tips := [Vector2i(15, 0), Vector2i(26, 1), Vector2i(31, 13), Vector2i(30, 26)]
		tip = tips[frame] + Vector2i(0, bob)
	elif action == "jump":
		tip = Vector2i(30, y + 10)
	elif action == "fall":
		tip = Vector2i(28, y + 23)
	_line(im, hand, tip, BLADE)
	Draw.dot(im, hand.x, hand.y, GOLD)
	Draw.dot(im, hand.x - 1, hand.y + 1, INK)
	if action == "hurt":
		Draw.dot(im, x + 3, y + 7, PINK())
	return im


static func PINK() -> Color:
	return Color("e6a496")


static func _line(im: Image, start: Vector2i, end: Vector2i, color: Color) -> void:
	var delta := end - start
	var steps: int = maxi(absi(delta.x), absi(delta.y))
	if steps == 0:
		Draw.dot(im, start.x, start.y, color)
		return
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		Draw.dot(im, roundi(start.x + delta.x * t), roundi(start.y + delta.y * t), color)
