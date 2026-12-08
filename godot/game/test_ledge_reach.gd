extends SceneTree
## Review fix test: the safe-room ledge must be reachable by a real jump from
## the floor — no teleporting player_y. Fails on PLATFORM.y = 176 (jump apex
## ~57px under discrete steps < 64px gap); passes once the ledge is at 192.
## Run: godot --headless --path godot --script res://game/test_ledge_reach.gd
const GameState = preload("res://game/state.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func fresh() -> RefCounted:
	var s: RefCounted = GameState.new()
	s.dismiss_story()
	return s


func _init() -> void:
	# 1. jump from the floor directly under the ledge: land ON the ledge
	var s: RefCounted = fresh()
	s.player_x = (float(GameState.PLATFORM.x1) + float(GameState.PLATFORM.x2)) / 2.0
	s.jump_pressed()
	var landed_on_ledge := false
	for i in range(180):
		s.step(1.0 / 60.0)
		if s.grounded and is_equal_approx(s.player_y, float(GameState.PLATFORM.y)):
			landed_on_ledge = true
			break
	check(landed_on_ledge, "a real jump from the floor reaches and lands on the ledge")

	# 2. walk off that ledge (reached by play, not by hand): coyote grace starts
	if landed_on_ledge:
		while s.player_x <= float(GameState.PLATFORM.x2) and s.grounded:
			s.move(1.0, 1.0 / 60.0)
		check(not s.grounded and s.coyote_t > 0.0, "walking off the reached ledge starts coyote grace")
		s.jump_pressed()
		s.step(1.0 / 60.0)
		check(s.vy < 0.0, "coyote jump fires after a walk-off reached in play")
	else:
		check(false, "walk-off path unreachable: the ledge was never landed on")
		check(false, "coyote jump unreachable in play")

	print("LEDGE REACH TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
