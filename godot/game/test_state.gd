extends SceneTree
## Headless tests for the done list. Run:
## godot --headless --path godot --script res://game/test_state.gd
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
	# 1. story screen dismisses on one input
	var s: RefCounted = GameState.new()
	check(s.phase == "story", "starts on the story screen")
	s.dismiss_story()
	check(s.phase == "play", "one input dismisses the story")

	# 2. light radius visibly changes who follows you
	s.zone = 1
	s.reset_zone_wisps()
	s.player_x = 40.0
	s.lantern_on = true
	s.step(0.016)
	var lit_aggro: int = s.aggro_count()
	s.lantern_on = false
	s.step(0.016)
	var dark_aggro: int = s.aggro_count()
	check(s.light_radius() < 150.0, "lantern out shrinks the radius")
	check(lit_aggro > dark_aggro, "lit lantern draws more wisps (%d vs %d)" % [lit_aggro, dark_aggro])
	check(dark_aggro == 0, "dark lantern: nobody at this distance hunts you")

	# 3. boss can ONLY be won with the lantern out
	var b: RefCounted = GameState.new()
	b.dismiss_story()
	b.zone = GameState.BOSS_ZONE
	b.player_x = GameState.BOSS_X
	b.lantern_on = true
	for i in range(20):
		b.attack()
	check(b.phase != "win", "no win with the lantern lit")
	check(b.boss_hp == GameState.BOSS_HP, "lit swings do no damage")
	b.lantern_on = false
	for i in range(GameState.BOSS_HP):
		b.attack()
	check(b.phase == "win", "lantern out: boss dies and win fires")
	var b2: RefCounted = GameState.new()
	b2.dismiss_story()
	b2.zone = 1
	b2.player_x = GameState.BOSS_X
	b2.lantern_on = false
	check(not b2.attack(), "no boss fight outside the gate zone")

	# 4. save and reload restores the zone
	var p: RefCounted = GameState.new()
	p.dismiss_story()
	p.move(1.0, 10.0) # reach exit -> zone 1
	check(p.zone == 1, "walking to the exit advances the zone")
	var path := "user://test_lantern.save"
	check(p.save_to(path), "save writes")
	var q: RefCounted = GameState.new()
	check(q.load_from(path), "load reads")
	check(q.zone == p.zone, "reload restores the zone")
	check(q.phase == "play" and q.lantern_on == p.lantern_on, "reload restores phase and lantern")

	# 5. safe room is safe; wisps can kill
	var d: RefCounted = GameState.new()
	d.dismiss_story()
	d.step(0.016)
	check(d.aggro_count() == 0, "safe room has no hunters")
	d.zone = 1
	d.reset_zone_wisps()
	d.lantern_on = true
	d.player_x = 220.0
	for i in range(2000):
		d.step(0.05)
	check(d.phase == "dead", "standing in the light long enough kills you")

	print("STATE TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
