extends SceneTree
## STEP 5+6 tests: the Wisp Mother can only be hurt with the lantern OUT,
## winning needs every hit, and difficulty numbers come from difficulty.json.
## Run: godot --headless --path godot --script res://game/test_boss.gd
const GameState = preload("res://game/state.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func boss_state() -> RefCounted:
	var b: RefCounted = GameState.new()
	b.dismiss_story()
	b.zone = GameState.BOSS_ZONE
	b.reset_zone_wisps()
	b.player_x = GameState.BOSS_X
	return b


func _init() -> void:
	# STEP 5: the lit lantern shields the boss; the win cannot fire while lit.
	var b: RefCounted = boss_state()
	b.lantern_on = true
	for i in range(20):
		check(not b.attack(), "lit swing %d does nothing" % i)
	check(b.swing_blocked_reason() == "shielded", "blocked reason says shielded while lit")
	check(b.boss_hp == GameState.BOSS_HP, "boss HP untouched while lit")
	check(b.phase == "play", "no win with the lantern lit")

	# Out of reach: no hit, no shield message either.
	var far: RefCounted = boss_state()
	far.lantern_on = false
	far.player_x = GameState.BOSS_X - 200.0
	check(not far.attack(), "swing out of reach does nothing")
	check(far.swing_blocked_reason() == "", "no shield message far from the boss")

	# Lantern OUT: every hit lands, win only on the last one.
	var d: RefCounted = boss_state()
	d.lantern_on = false
	var need: int = d.boss_hp
	for i in range(need - 1):
		check(d.attack(), "dark swing %d lands" % i)
		check(d.phase == "play", "no early win at %d hits" % (i + 1))
	check(d.attack() and d.phase == "win", "win fires exactly on the last hit")

	# STEP 6: the numbers really come from difficulty.json.
	var f := FileAccess.open("res://game/difficulty.json", FileAccess.READ)
	check(f != null, "difficulty.json exists")
	var data: Dictionary = {}
	if f != null:
		data = JSON.parse_string(f.get_as_text())
		f.close()
	var s: RefCounted = GameState.new()
	check(s.light_on == float(data.get("light_on", -1)), "lit radius from config")
	check(s.light_off == float(data.get("light_off", -1)), "dark radius from config")
	check(s.wisp_sight == float(data.get("wisp_sight", -1)), "wisp sight from config")
	check(s.wisp_speed == float(data.get("wisp_speed", -1)), "wisp speed from config")
	check(s.player_hp == int(data.get("player_hp", -1)), "player HP from config")
	check(s.boss_hp == int(data.get("boss_hp", -1)), "boss HP from config")
	# Changing a config value in the instance changes the game, not just a label.
	s.lantern_on = true
	s.light_on = 10.0
	check(s.light_radius() == 10.0, "rules read the config value, not the constant")

	print("BOSS+CONFIG TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
