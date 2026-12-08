extends Node2D
## Story 1 "The Lantern Debt" vertical slice. One story screen, three zones,
## the Wisp Mother. Controls: arrows/A-D move, L lantern, Space swing,
## F5 save, F9 load, any key dismisses the story screen.
const GameState = preload("res://game/state.gd")
const HeroArt = preload("res://tools/hero_art.gd")
const EnemyArt = preload("res://tools/enemy_art.gd")
const RuinsArt = preload("res://tools/ruins_art.gd")
const Sfx = preload("res://game/audio.gd")
const Feel = preload("res://game/feel.gd")
const VfxArt = preload("res://tools/vfx_art.gd")
const DepthArt = preload("res://tools/depth_art.gd")
const WorldArt = preload("res://tools/world_art.gd")
const ForestArt = preload("res://tools/forest_art.gd")

const SAVE_PATH := "user://lantern_debt.save"
const GROUND_Y := 240.0


## The painted scenes author their ground band at ForestArt.GROUND (300);
## shift them up so that band lands exactly on the slice floor (240).
static func painted_layer_y() -> float:
	return GROUND_Y - float(ForestArt.GROUND)


## Painted scenes end 60px above the screen bottom (360 - 60 = 300 on screen).
## This rect fills the rest with painted ground so no sky shows under the bushes.
static func painted_floor_rect() -> Rect2:
	var top := painted_layer_y() + 360.0
	return Rect2(0, top, 640, maxf(0.0, 360.0 - top))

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
var feel: RefCounted
var fx_tex: Dictionary = {} # slash/spark/dust frames + fx_digit_0..9
var depth_tex: Dictionary = {} # Phase 2: parallax background layers + light shaft
var world_tex: Dictionary = {} # Phase 3: slope + floating island, grid proof (visual only)
var feel_frame := 0
var feel_acc := 0.0
var swing_t := 0.0 # seconds left showing the slash arc
var paint_tex: Dictionary = {} # painted style: paint_far/mid/near/fore + tree pieces
var painted := false # T swaps pixel backgrounds for the painted set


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
	feel = Feel.new()
	var vfx: Dictionary = VfxArt.build()
	for n in vfx:
		fx_tex[n] = ImageTexture.create_from_image(vfx[n])
	var depth: Dictionary = DepthArt.build()
	for n in depth:
		if String(n).begins_with("bg_") or n == "fx_light_shaft":
			depth_tex[n] = ImageTexture.create_from_image(depth[n])
	var world: Dictionary = WorldArt.build()
	for n in ["world_slope_right", "world_island_small"]:
		world_tex[n] = ImageTexture.create_from_image(world[n])
	var painted_art: Dictionary = ForestArt.build()
	for n in painted_art:
		paint_tex[n] = ImageTexture.create_from_image(painted_art[n])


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
	elif e.is_action_pressed("jump"):
		s.jump_pressed()
	elif e.is_action_pressed("swing"):
		play("swing")
		var hit: bool = s.attack()
		swing_t = 0.18
		if hit:
			status = "The swing lands in the dark."
			feel.hit(0.8, true)
			feel.burst(s.player_x + 60.0, GROUND_Y - 60.0, 10, "spark")
			feel.digit(s.player_x + 60.0, GROUND_Y - 90.0, 1)
			# attack() can set phase to "win" right here, so the chime fires
			# here too (the step block below only runs while phase is "play").
			if s.phase == "win":
				play("win")
		elif s.swing_blocked_reason() == "shielded":
			status = "The light shields her. Put it out."
		else:
			status = ""
	elif e.is_action_pressed("style_toggle"):
		painted = not painted
		status = "Painted style." if painted else "Pixel style."
	elif e.is_action_pressed("save_game"):
		status = "Saved." if s.save_to(SAVE_PATH) else "Save failed."
	elif e.is_action_pressed("load_game"):
		status = "Loaded." if s.load_from(SAVE_PATH) else "No save yet."
		last_hp = s.player_hp # a restore is not damage: no fake hurt feedback
	elif e.is_action_pressed("restart"):
		if s.phase == "win" or s.phase == "dead":
			s = GameState.new()
			s.dismiss_story()
			last_hp = s.player_hp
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
	# Phase 1 feel runs on a fixed step with an accumulator (max 5 catch-up steps).
	feel_acc = minf(feel_acc + dt, Feel.STEP * 5.0)
	while feel_acc >= Feel.STEP:
		feel_acc -= Feel.STEP
		feel_frame += 1
		swing_t = maxf(0.0, swing_t - Feel.STEP)
		var world_moves: bool = feel.step(Feel.STEP)
		if s.phase == "play" and world_moves:
			var dir := Input.get_axis("move_left", "move_right")
			s.move(dir, Feel.STEP)
			s.step(Feel.STEP)
			if s.player_hp < last_hp:
				play("hurt")
				feel.hit(0.6, false)
				feel.burst(s.player_x, GROUND_Y - 60.0, 6, "spark")
				feel.digit(s.player_x, GROUND_Y - 100.0, last_hp - s.player_hp)
			last_hp = s.player_hp
			if s.phase == "dead":
				feel.hit(1.0, true)
				feel.burst(s.player_x, GROUND_Y - 60.0, 14, "dust")
	queue_redraw()


func _draw() -> void:
	# camera shake from one trauma value (offset = max * trauma^2), drawn as a shift
	var shake: Vector2 = feel.shake_offset(feel_frame)
	draw_set_transform(shake, 0.0, Vector2.ONE)
	# sky + ground
	var sky := Color("101828") if s.zone != 0 else Color("1a2436")
	draw_rect(Rect2(0, 0, 640, 360), sky)
	# Phase 2 depth: wide parallax scenes behind the play layer (2.5x to fill 640x360)
	var biome := "sunken" if s.zone == 0 else "court"
	for layer in [["far", 0.1], ["mid", 0.3], ["near", 0.6]]:
		var key: String = ("paint_%s" % layer[0]) if painted else ("bg_%s_%s" % [biome, layer[0]])
		var src: Dictionary = paint_tex if painted else depth_tex
		if src.has(key):
			var lw := 640.0
			var off: float = fposmod(s.player_x * float(layer[1]), lw)
			# painted scenes carry their ground band at y 300: shift up to the floor.
			var ly: float = painted_layer_y() if painted else 0.0
			draw_texture_rect(src[key], Rect2(-off, ly, lw, 360), false)
			draw_texture_rect(src[key], Rect2(lw - off, ly, lw, 360), false)
	# Painted floor fill: covers scene bottom (300) to screen bottom (360),
	# behind the foreground strip, so its gaps show moss instead of sky.
	if painted:
		draw_rect(painted_floor_rect(), ForestArt.MOSS_D.lerp(ForestArt.SKY_TOP, 0.25))
	# The great tree is baked into paint_near (it scrolls with the scene):
	# no second screen-fixed tree piece here, or two trees would overlap.
	if depth_tex.has("fx_light_shaft"):
		draw_texture_rect(depth_tex["fx_light_shaft"], Rect2(s.player_x - 40, 0, 80, GROUND_Y), false, Color(1, 1, 1, 0.5))
	for i in range(40):
		draw_texture_rect(tile_tex, Rect2(i * 16, GROUND_Y, 16, 16), false)
	# Phase 3 world proof: a slope sitting on the 16px grid and a floating island.
	# Visual only: these pieces have no collision in the slice yet.
	if world_tex.has("world_slope_right"):
		draw_texture_rect(world_tex["world_slope_right"], Rect2(32 * 16, GROUND_Y - 16, 16, 16), false)
	if world_tex.has("world_island_small"):
		draw_texture_rect(world_tex["world_island_small"], Rect2(28 * 16, GROUND_Y - 112, 32, 32), false)
	# the walkable ledge in the safe room (matches GameState.PLATFORM)
	if s.zone == int(GameState.PLATFORM.zone):
		for px in range(int(GameState.PLATFORM.x1), int(GameState.PLATFORM.x2), 16):
			draw_texture_rect(tile_tex, Rect2(px, GameState.PLATFORM.y, 16, 16), false)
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
	var hero_tint := Color(1.6, 1.6, 1.6) if feel.flash_t > 0.0 else Color(1, 1, 1)
	draw_texture_rect(tex, Rect2(s.player_x - 48, s.player_y - 96, 96, 96), false, hero_tint)
	# slash arc while a swing is fresh
	if swing_t > 0.0 and fx_tex.has("fx_slash_01"):
		var sf: int = clampi(int((0.18 - swing_t) / 0.06), 0, 2)
		draw_texture_rect(fx_tex["fx_slash_%02d" % (sf + 1)], Rect2(s.player_x + 20, s.player_y - 96, 72, 72), false)
	# pooled particles: sparks and dust from the feel pool, drawn small
	for p in feel.particles:
		if not p.active:
			continue
		var pc := Color("ffd166") if p.kind == "spark" else Color("9babad")
		draw_rect(Rect2(p.x, p.y, 3, 3), pc)
	# pooled damage digits, pixel font from the VFX art
	for d in feel.digits:
		if not d.active:
			continue
		var key := "fx_digit_%d" % clampi(d.value, 0, 9)
		if fx_tex.has(key):
			draw_texture_rect(fx_tex[key], Rect2(d.x, d.y, 15, 21), false)
	# Phase 2 foreground strip: scrolls slightly faster than the play layer.
	# Pixel strip keeps its exact draw form (test_fore_scale checks it is 1:1).
	var fore := "bg_%s_fore" % biome
	if not painted and depth_tex.has(fore):
		var foff: float = fposmod(s.player_x * 1.15, 640.0)
		draw_texture_rect(depth_tex[fore], Rect2(-foff, GROUND_Y + 8, 640, 80), false)
		draw_texture_rect(depth_tex[fore], Rect2(640 - foff, GROUND_Y + 8, 640, 80), false)
	# Painted foreground: same 640x80 size, same 1.15 scroll, drawn 1:1 too.
	if painted and paint_tex.has("paint_fore"):
		var pfoff: float = fposmod(s.player_x * 1.15, 640.0)
		draw_texture_rect(paint_tex["paint_fore"], Rect2(-pfoff, GROUND_Y + 8, 640, 80), false)
		draw_texture_rect(paint_tex["paint_fore"], Rect2(640 - pfoff, GROUND_Y + 8, 640, 80), false)
	# darkness, then the lantern light: the radius visibly changes
	draw_rect(Rect2(0, 0, 640, GROUND_Y), Color(0, 0, 0.02, 0.72))
	var r: float = s.light_radius()
	draw_circle(Vector2(s.player_x, s.player_y - 48), r, Color(1.0, 0.85, 0.5, 0.16 if s.lantern_on else 0.06))
	draw_arc(Vector2(s.player_x, s.player_y - 48), r, 0, TAU, 48, Color(1, 0.85, 0.5, 0.5), 1.5)
	# HUD
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(8, 20), "Zone: %s   HP: %d   Lantern: %s   Wisps hunting: %d" % [GameState.ZONES[s.zone], s.player_hp, "ON" if s.lantern_on else "OUT", s.aggro_count()], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e0e1dd"))
	draw_string(f, Vector2(8, 38), "Arrows move | W/Up jump | L lantern | Space swing | T style | F5/F9 save/load", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("778da9"))
	if status != "":
		draw_string(f, Vector2(8, 58), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffb703"))
	if s.phase == "story":
		draw_rect(Rect2(0, 0, 640, 360), Color(0, 0, 0, 0.85))
		draw_multiline_string(f, Vector2(40, 100), STORY, HORIZONTAL_ALIGNMENT_LEFT, 580, 16, -1, Color("e0e1dd"))
	elif s.phase == "win":
		draw_string(f, Vector2(140, 150), "The Lantern Debt - paid. Press R.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffd166"))
	elif s.phase == "dead":
		draw_string(f, Vector2(160, 150), "The light found her. Press R.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ef476f"))
