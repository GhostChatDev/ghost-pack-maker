extends SceneTree
## New headless test: the "light shields her" hint must only appear when the
## lantern actually blocks a hit on the boss (review finding on main.gd).
## Run: godot --headless --path godot --script res://game/test_swing_hint.gd
const GameState = preload("res://game/state.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	# safe room, lantern lit, far from any boss: no shield hint
	var s: RefCounted = GameState.new()
	s.dismiss_story()
	s.lantern_on = true
	s.player_x = 40.0
	check(not s.attack(), "safe-room swing does nothing")
	check(s.swing_blocked_reason() == "", "safe room: no 'shields her' reason")

	# flooded hall, lantern lit: still no boss here, no shield hint
	s.zone = 1
	s.reset_zone_wisps()
	s.player_x = GameState.BOSS_X
	check(not s.attack(), "hall swing does nothing")
	check(s.swing_blocked_reason() == "", "hall: no 'shields her' reason")

	# boss zone but out of reach: missed swing, not a shield
	s.zone = GameState.BOSS_ZONE
	s.player_x = 40.0
	check(s.swing_blocked_reason() == "", "boss zone, far away: no shield hint")

	# boss zone, in reach, lantern lit: the one case that IS shielded
	s.player_x = GameState.BOSS_X
	check(not s.attack(), "lit swing at the boss does no damage")
	check(s.swing_blocked_reason() == "shielded", "lit swing in reach: shielded")
	check(s.boss_hp == GameState.BOSS_HP, "shielded swing leaves boss hp alone")

	# lantern out, in reach: a real hit, no hint needed
	s.lantern_on = false
	check(s.attack(), "dark swing lands")
	check(s.swing_blocked_reason() == "", "landed hit: no shield reason")

	print("SWING HINT TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
