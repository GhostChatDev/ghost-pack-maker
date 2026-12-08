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


## Move left/right. Returns true when the exit was reached and the zone advanced.
func move(dir: float, dt: float) -> bool:
	if phase != "play":
		return false
	player_x = clampf(player_x + dir * SPEED * dt, 20.0, 620.0)
	if player_x >= EXIT_X and zone < BOSS_ZONE:
		zone += 1
		player_x = 40.0
		reset_zone_wisps()
		return true
	return false


func step(dt: float) -> void:
	if phase != "play":
		return
	hurt_cd = maxf(0.0, hurt_cd - dt)
	for w in wisps:
		var d: float = absf(w.x - player_x)
		# The light radius decides who notices you: lit lantern = seen from far.
		w.aggro = zone != 0 and d <= light_radius() + wisp_sight
		if w.aggro:
			w.x += signf(player_x - w.x) * wisp_speed * dt
			if absf(w.x - player_x) < 14.0 and hurt_cd <= 0.0:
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
		"player_hp": player_hp, "boss_hp": boss_hp, "phase": phase})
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
	reset_zone_wisps()
	return true
