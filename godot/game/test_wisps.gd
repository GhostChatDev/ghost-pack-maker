extends SceneTree
## STEP 3+4 tests: the lantern's radius changes who sees you, and wisps
## target while lit and lose the target when the light goes out.
## Run: godot --headless --path godot --script res://game/test_wisps.gd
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
	# STEP 3: the lantern has a big lit radius and a small dark one, and toggles.
	var s: RefCounted = GameState.new()
	s.dismiss_story()
	check(s.lantern_on, "lantern starts lit")
	check(s.light_radius() == GameState.LIGHT_ON, "lit radius is the big one")
	s.toggle_lantern()
	check(not s.lantern_on, "toggle puts it out")
	check(s.light_radius() == GameState.LIGHT_OFF, "dark radius is the small one")
	check(GameState.LIGHT_OFF < GameState.LIGHT_ON, "dark radius really is smaller")
	s.toggle_lantern()
	check(s.lantern_on and s.light_radius() == GameState.LIGHT_ON, "toggle lights it again")

	# STEP 4: a wisp at mid distance targets while lit, loses the target in the dark.
	var w: RefCounted = GameState.new()
	w.dismiss_story()
	w.zone = 1
	w.reset_zone_wisps()
	check(w.wisps.size() == 3, "flooded hall has three wisps")
	var mid: float = (GameState.LIGHT_OFF + GameState.LIGHT_ON) * 0.5 + GameState.WISP_SIGHT
	w.player_x = w.wisps[0].x - mid # in lit range, outside dark range
	w.lantern_on = true
	w.step(0.016)
	check(w.wisps[0].aggro, "wisp targets the player while the lantern is lit")
	check(w.aggro_count() >= 1, "aggro count sees the hunter")
	var wx: float = w.wisps[0].x
	w.step(0.5)
	check(w.wisps[0].x < wx, "a hunting wisp moves toward the player")
	w.lantern_on = false
	w.step(0.016)
	check(not w.wisps[0].aggro, "wisp loses the target when the light goes out")
	check(w.aggro_count() == 0, "no hunters in the dark at mid distance")
	wx = w.wisps[0].x
	w.step(0.5)
	check(is_equal_approx(w.wisps[0].x, wx), "a calm wisp stays put")

	# The safe room never hunts, lantern or not.
	var safe: RefCounted = GameState.new()
	safe.dismiss_story()
	safe.player_x = 300.0
	safe.lantern_on = true
	safe.step(1.0)
	check(safe.aggro_count() == 0 and safe.player_hp == GameState.PLAYER_HP, "safe room stays safe")

	# A lit lantern up close still hurts, with a cooldown between hits.
	var h: RefCounted = GameState.new()
	h.dismiss_story()
	h.zone = 1
	h.reset_zone_wisps()
	h.player_x = h.wisps[0].x
	h.lantern_on = true
	h.step(0.016)
	check(h.player_hp == GameState.PLAYER_HP - 1, "a touching hunter deals one hit")
	h.step(0.2)
	check(h.player_hp == GameState.PLAYER_HP - 1, "hurt cooldown blocks instant double hits")

	print("WISP TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
