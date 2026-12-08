extends Node2D
## Story 1 "The Lantern Debt" vertical slice. One story screen, three zones,
## the Wisp Mother. Controls: arrows/A-D move, L lantern, Space swing,
## F5 save, F9 load, any key dismisses the story screen.
const GameState = preload("res://game/state.gd")
const HeroArt = preload("res://tools/hero_art.gd")
const EnemyArt = preload("res://tools/enemy_art.gd")
const RuinsArt = preload("res://tools/ruins_art.gd")
const Sfx = preload("res://game/audio.gd")

const SAVE_PATH := "user://lantern_debt.save"
const GROUND_Y := 240.0
const SPR_SCALE := 3.0
const STORY := "The wanderer wakes in the flooded lower ruins with a lantern\nthat is not hers. It burns without oil, and it whispers the name\nof whoever it killed last. The wisps follow its light.\n\nReach the drowned gate. To beat the Wisp Mother: put the light out.\n\nPress any key."

var s: RefCounted
var hero_tex: Dictionary = {}
var wisp_tex: ImageTexture
var tile_tex: ImageTexture
var frame_t := 0.0
var status := ""
var players: Dictionary = {} # STEP 7: name -> AudioStreamPlayer, code-made sounds
var last_hp := 0
var shot_n := 0


func _ready() -> void:
	s = GameState.new()
	last_hp = s.player_hp
	for name in Sfx.all_sounds():
		var p := AudioStreamPlayer.new()
		p.stream = Sfx.to_stream(Sfx.all_sounds()[name])
		add_child(p)
		players[name] = p
	var hero: Dictionary = HeroArt.build()
	for n in hero:
		if String(n).begins_with("wanderer_idle"):
			hero_tex[n] = ImageTexture.create_from_image(hero[n])
	var enemies: Dictionary = EnemyArt.build()
	wisp_tex = ImageTexture.create_from_image(enemies["enemy_wisp_idle_01"])
	tile_tex = ImageTexture.create_from_image(RuinsArt.build()["ground_middle"])


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	# STEP 8: F12 saves the current frame as a PNG (works on any screen).
	if e.is_action_pressed("screenshot"):
		save_screenshot()
		return
	if s.phase == "story":
		s.dismiss_story()
		return
	# Every control goes through the input map actions (STEP 1), no raw keys.
	if e.is_action_pressed("lantern_toggle") or e.is_action_pressed("lantern_on") or e.is_action_pressed("lantern_out"):
		if e.is_action_pressed("lantern_on"):
			s.lantern_on = true
		elif e.is_action_pressed("lantern_out"):
			s.lantern_on = false
		else:
			s.toggle_lantern()
		play("lantern")
	elif e.is_action_pressed("swing"):
		play("swing")
		var hit: bool = s.attack()
		if hit:
			status = "The swing lands in the dark."
		elif s.swing_blocked_reason() == "shielded":
			status = "The light shields her. Put it out."
		else:
			status = ""
	elif e.is_action_pressed("save_game"):
		status = "Saved." if s.save_to(SAVE_PATH) else "Save failed."
	elif e.is_action_pressed("load_game"):
		status = "Loaded." if s.load_from(SAVE_PATH) else "No save yet."
	elif e.is_action_pressed("restart"):
		if s.phase == "win" or s.phase == "dead":
			s = GameState.new()
			s.dismiss_story()
			status = ""


func play(name: String) -> void:
	if players.has(name):
		players[name].play()


## STEP 8: save the frame to docs/shots (repo-relative when run from the repo).
func save_screenshot() -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var dir := ProjectSettings.globalize_path("res://").path_join("../docs/shots")
	DirAccess.make_dir_recursive_absolute(dir)
	shot_n += 1
	var path := dir.path_join("frame_%02d.png" % shot_n)
	img.save_png(path)
	status = "Screenshot: docs/shots/frame_%02d.png" % shot_n


func _process(dt: float) -> void:
	frame_t += dt
	if s.phase == "play":
		var dir := Input.get_axis("move_left", "move_right")
		s.move(dir, dt)
		s.step(dt)
		if s.player_hp < last_hp:
			play("hurt")
		last_hp = s.player_hp
		if s.phase == "win":
			play("win")
	queue_redraw()


func _draw() -> void:
	# sky + ground
	var sky := Color("101828") if s.zone != 0 else Color("1a2436")
	draw_rect(Rect2(0, 0, 640, 360), sky)
	for i in range(40):
		draw_texture_rect(tile_tex, Rect2(i * 16, GROUND_Y, 16, 16), false)
	# zone marker + exit
	if s.zone < GameState.BOSS_ZONE:
		draw_rect(Rect2(GameState.EXIT_X, GROUND_Y - 48, 6, 48), Color("3d5a80"))
	# boss at the drowned gate
	if s.zone == GameState.BOSS_ZONE:
		draw_texture_rect(wisp_tex, Rect2(GameState.BOSS_X - 48, GROUND_Y - 96, 96, 96), false, Color(1, 1, 1, 0.9))
		draw_rect(Rect2(GameState.BOSS_X - 40, GROUND_Y - 110, 80.0 * float(s.boss_hp) / GameState.BOSS_HP, 6), Color("8ecae6"))
	# wisps
	for w in s.wisps:
		var tint := Color("ffb703") if w.aggro else Color("8ecae6")
		draw_texture_rect(wisp_tex, Rect2(w.x - 24, GROUND_Y - 56 + sin(frame_t * 3.0 + w.x) * 4.0, 48, 48), false, tint)
	# hero
	var keys: Array = hero_tex.keys()
	keys.sort()
	var tex: ImageTexture = hero_tex[keys[int(frame_t * 6.0) % keys.size()]]
	draw_texture_rect(tex, Rect2(s.player_x - 48, GROUND_Y - 96, 96, 96), false)
	# darkness, then the lantern light: the radius visibly changes
	draw_rect(Rect2(0, 0, 640, GROUND_Y), Color(0, 0, 0.02, 0.72))
	var r: float = s.light_radius()
	draw_circle(Vector2(s.player_x, GROUND_Y - 48), r, Color(1.0, 0.85, 0.5, 0.16 if s.lantern_on else 0.06))
	draw_arc(Vector2(s.player_x, GROUND_Y - 48), r, 0, TAU, 48, Color(1, 0.85, 0.5, 0.5), 1.5)
	# HUD
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(8, 20), "Zone: %s   HP: %d   Lantern: %s   Wisps hunting: %d" % [GameState.ZONES[s.zone], s.player_hp, "ON" if s.lantern_on else "OUT", s.aggro_count()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e0e1dd"))
	draw_string(f, Vector2(8, 38), "Arrows move | L lantern | Space swing | F5 save | F9 load", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("778da9"))
	if status != "":
		draw_string(f, Vector2(8, 58), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffb703"))
	if s.phase == "story":
		draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, 0.85))
		draw_multiline_string(f, Vector2(40, 100), STORY, HORIZONTAL_ALIGNMENT_LEFT, 580, 16, -1, Color("e0e1dd"))
	elif s.phase == "win":
		draw_string(f, Vector2(140, 150), "The Lantern Debt - paid. Press R.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffd166"))
	elif s.phase == "dead":
		draw_string(f, Vector2(160, 150), "The light found her. Press R.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ef476f"))
