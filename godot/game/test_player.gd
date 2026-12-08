extends SceneTree
## STEP 2 tests: eight-way move, dodge roll with i-frames, three hit points.
## Run: godot --headless --path godot --script res://game/test_player.gd
const Player = preload("res://game/player.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	# 1. three hit points, three hits kill
	var p: RefCounted = Player.new()
	check(p.hp == 3, "player starts with 3 HP")
	check(p.hit(), "first hit lands")
	check(p.hit(), "second hit lands")
	check(p.hit() and p.dead(), "third hit kills")
	check(not p.hit(), "no damage after death")

	# 2. eight-way movement, diagonals not faster (measured mid-screen, no walls)
	var m: RefCounted = Player.new()
	m.pos = Vector2(300.0, 180.0)
	var start: Vector2 = m.pos
	m.move(Vector2.RIGHT, 0.5)
	check(m.pos.x > start.x and is_equal_approx(m.pos.y, start.y), "moves right")
	m.pos = start
	m.move(Vector2.UP, 0.5)
	check(m.pos.y < start.y, "moves up")
	m.pos = start
	m.move(Vector2(-1, 1), 0.5)
	var diag: float = m.pos.distance_to(start)
	m.pos = start
	m.move(Vector2.RIGHT, 0.5)
	var straight: float = m.pos.distance_to(start)
	check(absf(diag - straight) < 0.01, "diagonal speed equals straight speed")
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN,
			Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var q: RefCounted = Player.new()
		q.pos = Vector2(300.0, 180.0)
		var before: Vector2 = q.pos
		q.move(d, 0.1)
		check(q.pos.distance_to(before) > 0.0, "all 8 directions move: %s" % d)

	# 3. dodge roll: i-frames during, vulnerable after, cooldown blocks spam
	var r: RefCounted = Player.new()
	check(r.dodge(Vector2.RIGHT), "dodge starts")
	check(r.invulnerable(), "i-frames during the roll")
	check(not r.hit(), "hit during i-frames does nothing")
	check(r.hp == 3, "HP unchanged during i-frames")
	var x0: float = r.pos.x
	r.move(Vector2.ZERO, 0.1)
	check(r.pos.x > x0, "the roll moves the player even with no move input")
	check(not r.dodge(Vector2.LEFT), "cooldown blocks a second roll")
	for i in range(60):
		r.step(0.016)
	check(not r.invulnerable(), "i-frames end when the roll ends")
	check(r.hit() and r.hp == 2, "hit lands after the roll")
	check(r.dodge(Vector2.LEFT), "dodge ready again after cooldown")

	# 4. bounds keep the player on screen
	var b: RefCounted = Player.new()
	b.move(Vector2.LEFT, 100.0)
	check(b.pos.x >= Player.MIN_X, "left bound holds")
	b.move(Vector2.UP, 100.0)
	check(b.pos.y >= Player.MIN_Y, "top bound holds")

	print("PLAYER TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
