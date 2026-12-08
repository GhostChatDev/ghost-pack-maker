extends RefCounted
## Phase 1 "Feel": pure game-feel rules, no drawing. Tested headless.
## - trauma shake: offset = max * trauma^2, trauma decays
## - hit-stop: freezes the game for a few fixed steps on big hits
## - hit flash: a timer per target, no colour-only signals in the art itself
## - particle pool: fixed size, nothing allocated while playing
## - damage digits: pooled floaters with rise + fade-out steps

const STEP := 1.0 / 60.0
const MAX_PARTICLES := 96
const MAX_DIGITS := 16
const TRAUMA_DECAY := 1.8 # per second
const SHAKE_MAX := 10.0 # px at trauma 1

var trauma := 0.0
var hitstop_steps := 0
var flash_t := 0.0 # seconds left on the player hit flash
var reduced_motion := false
var particles: Array = []
var digits: Array = []
var _rng := RandomNumberGenerator.new()
var _shake_seed := 0


func _init(seed_value: int = 42) -> void:
	_rng.seed = seed_value
	for i in range(MAX_PARTICLES):
		particles.append({"active": false, "x": 0.0, "y": 0.0, "vx": 0.0, "vy": 0.0, "life": 0.0, "max_life": 0.0, "kind": "spark"})
	for i in range(MAX_DIGITS):
		digits.append({"active": false, "x": 0.0, "y": 0.0, "value": 0, "life": 0.0})


## A hit lands. power 0..1: small hits flash only, big hits add shake + hit-stop.
func hit(power: float, big: bool = false) -> void:
	trauma = clampf(trauma + power * 0.6, 0.0, 1.0)
	if not reduced_motion:
		flash_t = maxf(flash_t, 0.08)
	if big:
		hitstop_steps = maxi(hitstop_steps, 3) # 3 fixed steps ~ 50ms
		trauma = clampf(trauma + 0.25, 0.0, 1.0)


## Call once per fixed step with the raw dt. Returns false while hit-stop holds
## the world still (the caller skips its own step but still calls this).
func step(dt: float) -> bool:
	trauma = maxf(0.0, trauma - TRAUMA_DECAY * dt)
	flash_t = maxf(0.0, flash_t - dt)
	_step_particles(dt)
	_step_digits(dt)
	if hitstop_steps > 0:
		hitstop_steps -= 1
		return false
	return true


## Camera offset for this frame: deterministic per step, trauma^2 curve.
func shake_offset(frame: int) -> Vector2:
	if reduced_motion or trauma <= 0.0:
		return Vector2.ZERO
	var amp := SHAKE_MAX * trauma * trauma
	var a := _noise(frame, 0) * TAU
	var b := _noise(frame, 1) * TAU
	return Vector2(cos(a), sin(b)) * amp


## Deterministic hash noise in 0..1, same for a given frame (no RNG state).
func _noise(frame: int, channel: int) -> float:
	var h: int = (frame * 374761393 + channel * 668265263 + _shake_seed * 2246822519) & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff
	return float((h ^ (h >> 16)) % 4096) / 4096.0


func set_reduced_motion(on: bool) -> void:
	reduced_motion = on
	if on:
		flash_t = 0.0


## Spawn n particles of a kind at (x,y). Reuses inactive slots; never grows.
func burst(x: float, y: float, n: int, kind: String) -> int:
	var spawned := 0
	for p in particles:
		if spawned >= n:
			break
		if p.active:
			continue
		p.active = true
		p.x = x
		p.y = y
		var ang := _rng.randf() * TAU
		var speed := 40.0 + _rng.randf() * 80.0
		p.vx = cos(ang) * speed
		p.vy = sin(ang) * speed - (30.0 if kind == "dust" else 0.0)
		p.max_life = 0.25 + _rng.randf() * 0.2
		p.life = p.max_life
		p.kind = kind
		spawned += 1
	return spawned


func digit(x: float, y: float, value: int) -> bool:
	for d in digits:
		if d.active:
			continue
		d.active = true
		d.x = x
		d.y = y
		d.value = value
		d.life = 0.6
		return true
	return false


func active_particles() -> int:
	var n := 0
	for p in particles:
		if p.active:
			n += 1
	return n


func _step_particles(dt: float) -> void:
	for p in particles:
		if not p.active:
			continue
		p.life -= dt
		if p.life <= 0.0:
			p.active = false
			continue
		p.x += p.vx * dt
		p.y += p.vy * dt
		p.vy += 160.0 * dt # gravity


func _step_digits(dt: float) -> void:
	for d in digits:
		if not d.active:
			continue
		d.life -= dt
		d.y -= 30.0 * dt
		if d.life <= 0.0:
			d.active = false
