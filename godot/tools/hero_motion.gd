extends RefCounted
## Phase 1 "Feel": the wanderer's full motion set, same palette as hero_art.gd.
## Every frame is 32x32, facing right. Poses are parametric: one body draw,
## per-action offsets for crouch, lean, legs and blade, so clips stay consistent.
const Draw = preload("res://tools/draw.gd")
const INK := Color("172c32")
const CLOAK := Color("304751")
const CLOAK_LIGHT := Color("49636a")
const HAT := Color("665e4b")
const HAT_LIGHT := Color("a3996e")
const GLOW := Color("8dd9c6")
const BLADE := Color("dce7d2")
const GOLD := Color("ddb778")
const SCARF := Color("8c4755")

## name -> frame count. Wired into build_pack.gd FPS / ONE_SHOT lists.
const CLIPS := {
	"wanderer_jump_launch": 2, "wanderer_jump_rise": 2, "wanderer_jump_apex": 1,
	"wanderer_fall2": 2, "wanderer_land": 3, "wanderer_roll": 6,
	"wanderer_attack1": 4, "wanderer_attack2": 4, "wanderer_attack3": 4,
	"wanderer_heavy": 6, "wanderer_air_slam": 4, "wanderer_wall_slide": 2,
	"wanderer_wall_jump": 2, "wanderer_ledge_climb": 4, "wanderer_knockback": 2,
	"wanderer_death": 6, "wanderer_heal": 6, "wanderer_run_start": 2,
	"wanderer_run_stop": 2, "wanderer_scarf": 4,
}


static func build() -> Dictionary:
	var frames := {}
	for clip in CLIPS:
		for i in range(CLIPS[clip]):
			frames["%s_%02d" % [clip, i + 1]] = _frame(clip, i)
	return frames


static func _frame(clip: String, f: int) -> Image:
	var im := Draw.make(32, 32)
	if clip == "wanderer_scarf":
		_scarf(im, f)
		return im
	# pose: crouch (body y offset), lean (x shift of head), leg spread, blade angle
	var crouch := 0
	var lean := 0
	var legs := 2
	var blade := Vector2i(27, 12) # tip relative to hand at (20,18)
	match clip:
		"wanderer_jump_launch":
			crouch = [3, 1][f]
			legs = 1
		"wanderer_jump_rise":
			crouch = [-2, -3][f]
			legs = 4
			blade = Vector2i(25, 6)
		"wanderer_jump_apex":
			crouch = -3
			legs = 5
			blade = Vector2i(26, 8)
		"wanderer_fall2":
			crouch = -1
			legs = 3 + f
			blade = Vector2i(24, 20)
		"wanderer_land":
			crouch = [4, 2, 0][f]
			legs = 1
		"wanderer_roll":
			_roll(im, f)
			return im
		"wanderer_attack1":
			lean = 1
			blade = [Vector2i(18, 4), Vector2i(28, 8), Vector2i(31, 16), Vector2i(26, 21)][f]
		"wanderer_attack2":
			lean = 1
			blade = [Vector2i(28, 22), Vector2i(31, 14), Vector2i(26, 5), Vector2i(19, 8)][f]
		"wanderer_attack3":
			lean = 2
			crouch = [1, 0, 0, 1][f]
			blade = [Vector2i(16, 6), Vector2i(30, 6), Vector2i(31, 18), Vector2i(24, 24)][f]
		"wanderer_heavy":
			lean = [0, -1, -1, 2, 2, 1][f]
			crouch = [1, 2, 2, 0, 1, 0][f]
			blade = [Vector2i(14, 2), Vector2i(12, 0), Vector2i(13, 1), Vector2i(30, 10), Vector2i(31, 22), Vector2i(27, 24)][f]
		"wanderer_air_slam":
			crouch = [-2, -1, 2, 4][f]
			legs = 1
			blade = [Vector2i(24, 2), Vector2i(26, 6), Vector2i(22, 26), Vector2i(22, 28)][f]
		"wanderer_wall_slide":
			lean = -2
			legs = 1 + f
			blade = Vector2i(16, 24)
		"wanderer_wall_jump":
			lean = 2
			crouch = -2
			legs = 4
			blade = Vector2i(28, 6)
		"wanderer_ledge_climb":
			crouch = [4, 2, -1, -3][f]
			legs = 1
			blade = Vector2i(18, 4)
		"wanderer_knockback":
			lean = [-2, -3][f]
			crouch = -1
			legs = 4
			blade = Vector2i(14, 22)
		"wanderer_death":
			_death(im, f)
			return im
		"wanderer_heal":
			crouch = [1, 1, 0, 0, 0, 0][f]
			legs = 1
			blade = Vector2i(16, 26)
		"wanderer_run_start":
			lean = 1 + f
			legs = 2 + f
		"wanderer_run_stop":
			lean = [2, 0][f]
			crouch = [1, 0][f]
			legs = 1
	_body(im, crouch, lean, legs, blade)
	if clip == "wanderer_heal" and f >= 2:
		for k in range(f - 1):
			Draw.dot(im, 12 + k * 3, 8 - k, GLOW)
	return im


static func _body(im: Image, crouch: int, lean: int, legs: int, blade: Vector2i) -> void:
	var y := crouch
	Draw.rect(im, 12 - legs / 2, 25 + y, 3, 5 - mini(y, 3), INK)
	Draw.rect(im, 17 + legs / 2, 25 + y, 3, 5 - mini(y, 3), INK)
	Draw.rect(im, 10, 14 + y, 12, 12, INK)
	Draw.rect(im, 11, 15 + y, 10, 9, CLOAK)
	Draw.rect(im, 11, 15 + y, 4, 3, CLOAK_LIGHT)
	Draw.rect(im, 10 + lean, 6 + y, 11, 8, INK)
	Draw.rect(im, 11 + lean, 7 + y, 9, 5, HAT)
	Draw.rect(im, 9 + lean, 5 + y, 13, 2, HAT_LIGHT)
	Draw.rect(im, 17 + lean, 9 + y, 3, 2, GLOW)
	var hand := Vector2i(20, 18 + y)
	var tip := blade + Vector2i(0, y)
	var d := tip - hand
	var steps: int = maxi(absi(d.x), absi(d.y))
	for i in range(steps + 1):
		var t := float(i) / float(maxi(steps, 1))
		Draw.dot(im, roundi(hand.x + d.x * t), roundi(hand.y + d.y * t), BLADE)
	Draw.rect(im, hand.x - 1, hand.y - 1, 3, 3, GOLD)


## Roll: a tucked ball that rotates; frames 4-5 are the afterimage (dimmer trail).
static func _roll(im: Image, f: int) -> void:
	var dim := f >= 4
	var cloak := CLOAK.darkened(0.45) if dim else CLOAK
	var ink := INK.darkened(0.4) if dim else INK
	var cx := 16 + (f % 4) * 2
	Draw.ellipse(im, cx, 22, 8, 7, ink)
	Draw.ellipse(im, cx, 22, 6, 5, cloak)
	var ang := float(f) * TAU / 6.0
	Draw.dot(im, cx + roundi(cos(ang) * 4.0), 22 + roundi(sin(ang) * 3.0), GLOW if not dim else GLOW.darkened(0.5))
	Draw.rect(im, cx - 5, 16, 10, 2, HAT if not dim else HAT.darkened(0.45))
	if dim:
		for k in range(3):
			Draw.dot(im, cx - 10 - k * 2, 22, Color(0.30, 0.39, 0.42, 1.0))


## Death: sinks and folds over 6 frames, glow fades out last.
static func _death(im: Image, f: int) -> void:
	var sink := f * 2
	var w := 12 - f
	Draw.rect(im, 16 - w / 2, 26 + mini(sink, 4), w, maxi(6 - f, 1), INK)
	Draw.rect(im, 17 - w / 2, 27 + mini(sink, 4), maxi(w - 2, 1), maxi(4 - f, 1), CLOAK)
	Draw.rect(im, 12 + f, 20 + sink, 8 - f, 5, HAT)
	Draw.rect(im, 10 + f, 19 + sink, 10 - f, 2, HAT_LIGHT)
	if f < 4:
		Draw.dot(im, 18 + f, 23 + sink, GLOW)
	if f >= 3:
		for k in range(f):
			Draw.dot(im, 8 + k * 4, 30, INK)
	Draw.rect(im, 22, 29, 8, 2, BLADE)


## Scarf strip: 16x8 overlay drawn behind any pose at the neck (10,14).
static func _scarf(im: Image, f: int) -> void:
	var s := Draw.make(16, 8)
	for i in range(12):
		var wave := roundi(sin(float(i) * 0.7 + float(f) * 1.4) * 2.0)
		var w: int = 3 if i < 3 else 2
		Draw.rect(s, 13 - i, 3 + wave, 1, w, SCARF if i % 4 != 3 else SCARF.lightened(0.15))
	im.blit_rect(s, Rect2i(0, 0, 16, 8), Vector2i(0, 10))
