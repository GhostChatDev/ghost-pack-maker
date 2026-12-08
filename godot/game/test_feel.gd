extends SceneTree
## Headless tests for the feel module. Run:
## godot --headless --path godot --script res://game/test_feel.gd
const Feel = preload("res://game/feel.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	var f: RefCounted = Feel.new(7)
	# shake: trauma^2 curve, decays to zero, deterministic per frame
	f.hit(1.0)
	var o1: Vector2 = f.shake_offset(10)
	var o2: Vector2 = f.shake_offset(10)
	check(o1 == o2, "shake is deterministic per frame")
	check(o1.length() > 0.0, "hit produces shake")
	check(o1.length() <= Feel.SHAKE_MAX + 0.001, "shake never exceeds the max")
	for i in range(200):
		f.step(Feel.STEP)
	check(f.trauma == 0.0, "trauma decays to zero")
	check(f.shake_offset(10) == Vector2.ZERO, "no shake when calm")
	# trauma^2: half trauma shakes at most a quarter of max
	var g: RefCounted = Feel.new(7)
	g.trauma = 0.5
	check(g.shake_offset(3).length() <= Feel.SHAKE_MAX * 0.25 + 0.001, "half trauma = quarter shake (trauma^2)")
	# hit-stop: big hit holds the world for 3 steps then resumes
	var h: RefCounted = Feel.new()
	h.hit(1.0, true)
	var held := 0
	for i in range(10):
		if not h.step(Feel.STEP):
			held += 1
	check(held == 3, "big hit freezes exactly 3 steps (%d)" % held)
	check(h.step(Feel.STEP), "world resumes after hit-stop")
	var s: RefCounted = Feel.new()
	s.hit(0.3)
	check(s.step(Feel.STEP), "small hit never freezes")
	# flash timer runs out
	var fl: RefCounted = Feel.new()
	fl.hit(0.5)
	check(fl.flash_t > 0.0, "hit starts a flash")
	for i in range(10):
		fl.step(Feel.STEP)
	check(fl.flash_t == 0.0, "flash expires")
	# reduced motion kills shake and flash
	var r: RefCounted = Feel.new()
	r.set_reduced_motion(true)
	r.hit(1.0, true)
	check(r.shake_offset(5) == Vector2.ZERO, "reduced motion: no shake")
	check(r.flash_t == 0.0, "reduced motion: no flash")
	# particle pool: fixed size, reuse, never grows
	var p: RefCounted = Feel.new(3)
	check(p.burst(10.0, 10.0, 8, "spark") == 8, "burst spawns 8 sparks")
	check(p.particles.size() == Feel.MAX_PARTICLES, "pool size never grows")
	check(p.burst(0.0, 0.0, Feel.MAX_PARTICLES, "dust") == Feel.MAX_PARTICLES - 8, "pool caps at its size")
	check(p.burst(0.0, 0.0, 4, "spark") == 0, "full pool spawns nothing, no crash")
	for i in range(120):
		p.step(Feel.STEP)
	check(p.active_particles() == 0, "all particles expire")
	check(p.burst(1.0, 1.0, 8, "spark") == 8, "slots are reused after expiry")
	# same seed = same burst
	var p2: RefCounted = Feel.new(3)
	p2.burst(10.0, 10.0, 8, "spark")
	var p3: RefCounted = Feel.new(3)
	p3.burst(10.0, 10.0, 8, "spark")
	check(p2.particles[0].vx == p3.particles[0].vx, "same seed = same burst")
	# digits: rise, expire, pool caps
	var d: RefCounted = Feel.new()
	check(d.digit(20.0, 30.0, 12), "digit spawns")
	var y0: float = d.digits[0].y
	d.step(Feel.STEP)
	check(d.digits[0].y < y0, "digit rises")
	for i in range(60):
		d.step(Feel.STEP)
	check(not d.digits[0].active, "digit expires")
	var full := 0
	for i in range(Feel.MAX_DIGITS + 4):
		if d.digit(0.0, 0.0, i):
			full += 1
	check(full == Feel.MAX_DIGITS, "digit pool caps at %d" % Feel.MAX_DIGITS)
	print("FEEL TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
