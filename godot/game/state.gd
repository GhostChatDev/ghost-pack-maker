extends RefCounted
## Story 1 "The Lantern Debt": pure game rules, no nodes and no drawing.
## One mechanic: the lantern's light is how you see AND how the wisps find you.
## Tested headless by res://game/test_state.gd.

const ZONES := ["safe_room", "flooded_hall", "drowned_gate"]
const BOSS_ZONE := 2
const BOSS_X := 480.0
const BOSS_HP := 6
const LIGHT_ON := 150.0
const LIGHT_OFF := 45.0
const WISP_SIGHT := 30.0
const PLAYER_HP := 5
const EXIT_X := 600.0
const SPEED := 120.0
## Jump physics (gap-list item A1): gravity, ~100ms coyote grace after leaving
## a ledge, ~100ms buffer so a jump pressed just before landing still counts.
const GROUND_Y := 240.0
const GRAVITY := 900.0
const JUMP_VY := -330.0
const COYOTE_TIME := 0.1
const BUFFER_TIME := 0.1
## One walkable ledge in the safe room: land on it from above, walk off it.
## y=192: 48px above the floor, inside the discrete jump apex (~58px), on the
## 16px grid. y=176 was unreachable by a real jump (proven by test_ledge_reach.gd).
const PLATFORM := {"x1": 300.0, "x2": 380.0, "y": 192.0, "zone": 0}

var phase := "story" # story -> play -> win | dead
var zone := 0
var lantern_on := true
var player_x := 40.0
var player_hp := PLAYER_HP
var boss_hp := BOSS_HP
var hurt_cd := 0.0
var wisps: Array = [] # each {"x": float, "aggro": bool}
## STEP 6: every difficulty number lives in difficulty.json; the constants
## above are only the fallback defaults when the file is missing.
var light_on := LIGHT_ON
var light_off := LIGHT_OFF
var wisp_sight := WISP_SIGHT
var wisp_speed := 60.0
var hurt_cooldown := 1.0
var player_y := GROUND_Y # feet position; GROUND_Y is the floor
var vy := 0.0
var grounded := true
var coyote_t := 0.0
var jump_buffer_t := 0.0


func _init() -> void:
	_load_difficulty()
	reset_zone_wisps()


func _load_difficulty() -> void:
	var f := FileAccess.open("res://game/difficulty.json", FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (data is Dictionary):
		return
	light_on = float(data.get("light_on", LIGHT_ON))
	light_off = float(data.get("light_off", LIGHT_OFF))
	wisp_sight = float(data.get("wisp_sight", WISP_SIGHT))
	wisp_speed = float(data.get("wisp_speed", 60.0))
	hurt_cooldown = float(data.get("hurt_cooldown", 1.0))
	player_hp = int(data.get("player_hp", PLAYER_HP))
	boss_hp = int(data.get("boss_hp", BOSS_HP))


func reset_zone_wisps() -> void:
	wisps = []
	if zone == 1:
		for x in [220.0, 340.0, 460.0]:
			wisps.append({"x": x, "aggro": false})
	elif zone == BOSS_ZONE:
		for x in [200.0, 320.0]:
			wisps.append({"x": x, "aggro": false})


func light_radius() -> float:
	return light_on if lantern_on else light_off


func dismiss_story() -> void:
	if phase == "story":
		phase = "play"


func toggle_lantern() -> void:
	lantern_on = not lantern_on


func aggro_count() -> int:
	var n := 0
	for w in wisps:
		if w.aggro:
			n += 1
	return n


## The floor under x: the ledge only counts when the feet are at or above it
## (one-way platform: you can walk and jump under it from the ground).
func floor_y_at(x: float) -> float:
	if zone == int(PLATFORM.zone) and x >= PLATFORM.x1 and x <= PLATFORM.x2 and player_y <= float(PLATFORM.y) + 0.5:
		return float(PLATFORM.y)
	return GROUND_Y


## A jump key press: remembered for BUFFER_TIME so it fires on landing.
func jump_pressed() -> void:
	if phase == "play":
		jump_buffer_t = BUFFER_TIME


## Gravity, landing, coyote grace and the buffered jump. One fixed step.
func _step_vertical(dt: float) -> void:
	coyote_t = maxf(0.0, coyote_t - dt)
	jump_buffer_t = maxf(0.0, jump_buffer_t - dt)
	if jump_buffer_t > 0.0 and (grounded or coyote_t > 0.0):
		vy = JUMP_VY
		grounded = false
		coyote_t = 0.0
		jump_buffer_t = 0.0
	if not grounded:
		var prev_y := player_y
		vy += GRAVITY * dt
		player_y += vy * dt
		var fy := GROUND_Y
		# One-way ledge: crossed from above THIS step (prev_y, not the new y —
		# a fast fall can step past the ledge top and must still land on it).
		if zone == int(PLATFORM.zone) and player_x >= PLATFORM.x1 and player_x <= PLATFORM.x2 \
				and prev_y <= float(PLATFORM.y) + 0.5 and vy >= 0.0:
			fy = float(PLATFORM.y)
		if vy >= 0.0 and player_y >= fy:
			player_y = fy
			vy = 0.0
			grounded = true


## Move left/right. Returns true when the exit was reached and the zone advanced.
func move(dir: float, dt: float) -> bool:
	if phase != "play":
		return false
	player_x = clampf(player_x + dir * SPEED * dt, 20.0, 620.0)
	# Walking off a ledge: not grounded any more, but coyote grace starts now.
	if grounded:
		var fy := floor_y_at(player_x)
		if fy > player_y + 0.5:
			grounded = false
			vy = 0.0
			coyote_t = COYOTE_TIME
	if player_x >= EXIT_X and zone < BOSS_ZONE:
		zone += 1
		player_x = 40.0
		player_y = GROUND_Y
		vy = 0.0
		grounded = true
		reset_zone_wisps()
		return true
	return false


func step(dt: float) -> void:
	if phase != "play":
		return
	hurt_cd = maxf(0.0, hurt_cd - dt)
	_step_vertical(dt)
	for w in wisps:
		var d: float = absf(w.x - player_x)
		# The light radius decides who notices you: lit lantern = seen from far.
		w.aggro = zone != 0 and d <= light_radius() + wisp_sight
		if w.aggro:
			w.x += signf(player_x - w.x) * wisp_speed * dt
			# Wisps drift at ground level: up on the ledge you are out of reach.
			if absf(w.x - player_x) < 14.0 and absf(player_y - GROUND_Y) < 24.0 and hurt_cd <= 0.0:
				player_hp -= 1
				hurt_cd = hurt_cooldown
				if player_hp <= 0:
					phase = "dead"


## Why a swing that returned false did nothing. Only "shielded" means the
## lantern blocked a hit on the boss; anywhere else there is nothing to shield.
func swing_blocked_reason() -> String:
	if phase != "play" or zone != BOSS_ZONE:
		return ""
	if absf(player_x - BOSS_X) > 60.0:
		return ""
	if lantern_on:
		return "shielded"
	return ""


## Swing at the Wisp Mother. The lantern must be OUT or the hit does nothing.
func attack() -> bool:
	if phase != "play" or zone != BOSS_ZONE:
		return false
	if absf(player_x - BOSS_X) > 60.0:
		return false
	if lantern_on:
		return false
	boss_hp -= 1
	if boss_hp <= 0:
		phase = "win"
	return true


func save_to(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_var({"zone": zone, "lantern_on": lantern_on, "player_x": player_x,
		"player_hp": player_hp, "boss_hp": boss_hp, "phase": phase,
		"player_y": player_y, "vy": vy})
	f.close()
	return true


func load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var data: Variant = f.get_var()
	f.close()
	if not (data is Dictionary):
		return false
	var z: int = int(data.get("zone", 0))
	if z < 0 or z >= ZONES.size():
		return false
	zone = z
	lantern_on = bool(data.get("lantern_on", true))
	player_x = float(data.get("player_x", 40.0))
	player_hp = int(data.get("player_hp", PLAYER_HP))
	boss_hp = int(data.get("boss_hp", BOSS_HP))
	phase = String(data.get("phase", "play"))
	player_y = float(data.get("player_y", GROUND_Y))
	vy = float(data.get("vy", 0.0))
	grounded = player_y >= floor_y_at(player_x) - 0.01
	coyote_t = 0.0
	jump_buffer_t = 0.0
	reset_zone_wisps()
	return true
