extends SceneTree
## Gap-list A1 tests: gravity + landing, ~100ms coyote grace after walking off
## a ledge, ~100ms jump buffer before landing. Fails if coyote or buffer = 0.
## Run: godot --headless --path godot --script res://game/test_jump.gd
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
	# 1. gravity: jump rises, comes back down, lands exactly on the floor
	var s: RefCounted = fresh()
	check(s.grounded and s.player_y == GameState.GROUND_Y, "starts on the floor")
	s.jump_pressed()
	s.step(1.0 / 60.0)
	check(s.vy < 0.0 and not s.grounded, "jump leaves the ground going up")
	var top: float = s.player_y
	for i in range(20):
		s.step(1.0 / 60.0)
		top = minf(top, s.player_y)
	check(s.player_y < top + 1.0 or s.vy != 0.0, "still in the air mid-jump")
	check(top < GameState.GROUND_Y - 20.0, "the jump gains real height")
	for i in range(120):
		s.step(1.0 / 60.0)
	check(s.grounded and is_equal_approx(s.player_y, GameState.GROUND_Y), "lands back on the floor")
	check(s.vy == 0.0, "velocity resets on landing")

	# 2. coyote: walk off the ledge, jump ~80ms later still counts
	var c: RefCounted = fresh()
	c.player_x = float(GameState.PLATFORM.x2)
	c.player_y = float(GameState.PLATFORM.y)
	check(c.floor_y_at(c.player_x) == float(GameState.PLATFORM.y), "ledge is the floor while on it")
	c.move(1.0, 1.0 / 60.0) # one step off the right edge
	check(not c.grounded and c.coyote_t > 0.0, "walking off starts the coyote grace")
	for i in range(4): # ~67ms: safely inside the ~100ms window, off the float edge
		c.step(1.0 / 60.0)
	c.jump_pressed()
	c.step(1.0 / 60.0)
	check(c.vy < 0.0, "jump just after leaving the ledge still counts (coyote)")

	# 3. no coyote forever: ~180ms after the ledge, the jump must NOT fire
	var l: RefCounted = fresh()
	l.player_x = float(GameState.PLATFORM.x2)
	l.player_y = float(GameState.PLATFORM.y)
	l.move(1.0, 1.0 / 60.0)
	for i in range(11): # ~183ms, past the window
		l.step(1.0 / 60.0)
	l.jump_pressed()
	l.step(1.0 / 60.0)
	check(l.vy >= 0.0, "late jump after the grace window does not fire")

	# 4. buffer: press jump ~80ms before landing, it fires on touchdown
	var b: RefCounted = fresh()
	b.jump_pressed()
	b.step(1.0 / 60.0)
	var steps := 0
	while not b.grounded and steps < 200:
		b.step(1.0 / 60.0)
		steps += 1
	check(b.grounded, "first jump landed")
	# jump again and press mid-fall near the floor
	b.jump_pressed()
	b.step(1.0 / 60.0)
	steps = 0
	while b.vy < 0.0 and steps < 200:
		b.step(1.0 / 60.0)
		steps += 1
	# falling now; wait until close to the floor (~5 steps before landing)
	var land_in := 0
	var sim: RefCounted = GameState.new()
	sim.dismiss_story()
	sim.player_y = b.player_y
	sim.vy = b.vy
	sim.grounded = false
	while not sim.grounded and land_in < 200:
		sim.step(1.0 / 60.0)
		land_in += 1
	for i in range(maxi(0, land_in - 4)):
		b.step(1.0 / 60.0)
	b.jump_pressed() # ~50ms before touchdown: inside the buffer window, off the float edge
	for i in range(8):
		b.step(1.0 / 60.0)
	check(b.vy < 0.0 and not b.grounded, "jump pressed just before landing fires on touchdown (buffer)")

	# 5. the buffer expires: pressed too early, it must NOT fire later
	var e: RefCounted = fresh()
	e.player_y = GameState.GROUND_Y - 150.0
	e.vy = 0.0
	e.grounded = false
	e.jump_pressed() # ~570ms before landing: outside the window
	for i in range(60):
		e.step(1.0 / 60.0)
	check(e.grounded and e.vy == 0.0, "too-early press is forgotten, no ghost jump")

	print("JUMP TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
