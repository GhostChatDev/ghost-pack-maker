extends SceneTree
## Run: godot --headless --path godot --script res://tools/build_pack.gd -- <output folder> [ruins]
## Makes the art, runs the QA checks, trims and packs one atlas, writes JSON, preview and zip.
const Art = preload("res://tools/art.gd")
const RuinsArt = preload("res://tools/ruins_art.gd")
const HeroArt = preload("res://tools/hero_art.gd")
const EnemyArt = preload("res://tools/enemy_art.gd")
const HeroMotion = preload("res://tools/hero_motion.gd")
const VfxArt = preload("res://tools/vfx_art.gd")
const DepthArt = preload("res://tools/depth_art.gd")
const WorldArt = preload("res://tools/world_art.gd")
const ForestArt = preload("res://tools/forest_art.gd")
const Draw = preload("res://tools/draw.gd")

const PAD := 2
const ATLAS_W := 128
const MAX_SIDE := 4096
const SAFE := "^[a-z0-9_.-]+$"
const FPS := {"crab_walk": 8, "coin_spin": 10, "wanderer_idle": 6, "wanderer_run": 10,
	"wanderer_jump": 1, "wanderer_fall": 1, "wanderer_hurt": 1, "wanderer_attack": 10,
	"wanderer_jump_launch": 8, "wanderer_jump_rise": 8, "wanderer_jump_apex": 1,
	"wanderer_fall2": 8, "wanderer_land": 12, "wanderer_roll": 12,
	"wanderer_attack1": 12, "wanderer_attack2": 12, "wanderer_attack3": 12,
	"wanderer_heavy": 10, "wanderer_air_slam": 12, "wanderer_wall_slide": 6,
	"wanderer_wall_jump": 10, "wanderer_ledge_climb": 10, "wanderer_knockback": 10,
	"wanderer_death": 8, "wanderer_heal": 8, "wanderer_run_start": 12,
	"wanderer_run_stop": 12, "wanderer_scarf": 8,
	"fx_slash": 18, "fx_spark": 18, "fx_dust": 12,
	"amb_birds": 6, "amb_leaves": 6, "amb_shimmer": 8, "amb_motes": 4}
const ONE_SHOT_ANIMATIONS := ["wanderer_jump", "wanderer_hurt", "wanderer_attack",
	"enemy_sentry_attack", "enemy_sentry_hurt", "enemy_wisp_attack", "enemy_wisp_hurt",
	"enemy_bruiser_attack", "enemy_bruiser_hurt",
	"wanderer_jump_launch", "wanderer_jump_rise", "wanderer_jump_apex",
	"wanderer_land", "wanderer_roll", "wanderer_attack1", "wanderer_attack2",
	"wanderer_attack3", "wanderer_heavy", "wanderer_air_slam", "wanderer_wall_jump",
	"wanderer_ledge_climb", "wanderer_knockback", "wanderer_death", "wanderer_heal",
	"wanderer_run_start", "wanderer_run_stop", "fx_slash", "fx_spark", "fx_dust"]
const PACK_VERSION := "1.0.0"

var pack_name := "Tidepool Town"
var pack_slug := "tidepool-town"
var is_ruins := false
var issues: Array = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "out"
	if args.size() > 1:
		if args[1] != "ruins":
			push_error("Unknown pack: " + args[1])
			quit(1)
			return
		is_ruins = true
		pack_name = "Mossbound Ruins"
		pack_slug = "mossbound-ruins"
	out_dir = ProjectSettings.globalize_path(out_dir) if out_dir.begins_with("res://") else out_dir
	DirAccess.make_dir_recursive_absolute(out_dir + "/pack/singles")

	var art: Dictionary = RuinsArt.build() if is_ruins else Art.build()
	if is_ruins:
		art.merge(HeroArt.build())
		art.merge(HeroMotion.build())
		art.merge(EnemyArt.build())
		art.merge(VfxArt.build())
		art.merge(DepthArt.build())
		var world: Dictionary = WorldArt.build()
		art.merge(world)
		art.merge(WorldArt.biomes(world))
	var names: Array = art.keys()
	names.sort()
	var qa: Dictionary = _run_qa(art, names)
	_write_json(out_dir + "/qa_report.json", qa)
	print("QA: %d checks, %d errors, %d warnings" % [qa.checks, qa.errors, qa.warnings])
	for i in issues:
		print("  [%s] %s: %s" % [i.severity, i.file, i.message])
	if qa.errors > 0:
		push_error("QA failed, nothing packed.")
		quit(1)
		return

	# Wide background scenes ship as standalone layer PNGs (like real parallax
	# packs), not crammed into the sprite atlas or the sprite preview grid.
	if is_ruins:
		_write_json(out_dir + "/pack/palettes.json", WorldArt.palettes())
	var sprite_names: Array = []
	var layer_names: Array = []
	for n in names:
		if String(n).begins_with("bg_"):
			layer_names.append(n)
		else:
			sprite_names.append(n)
	if layer_names.size() > 0:
		DirAccess.make_dir_recursive_absolute(out_dir + "/pack/layers")
		var layers := {}
		for n in layer_names:
			(art[n] as Image).save_png(out_dir + "/pack/layers/%s.png" % n)
			var factor := 1.15 if String(n).ends_with("_fore") else (0.1 if String(n).ends_with("_far") else (0.3 if String(n).ends_with("_mid") else 0.6))
			layers[n] = {"file": "layers/%s.png" % n, "parallax": factor,
				"width": (art[n] as Image).get_width(), "height": (art[n] as Image).get_height()}
		_write_json(out_dir + "/pack/layers.json", layers)
		# Phase 5: the painted style ships beside the pixel one. Layers and tree
		# pieces go to layers/painted/ + painted.json; the atlas is untouched.
		var painted: Dictionary = ForestArt.build()
		DirAccess.make_dir_recursive_absolute(out_dir + "/pack/layers/painted")
		var painted_json := {}
		var factors: Dictionary = ForestArt.factors()
		for pn in painted:
			var pim: Image = painted[pn]
			var rel := "layers/painted/%s.png" % pn
			pim.save_png(out_dir + "/pack/" + rel)
			painted_json[pn] = {"file": rel, "width": pim.get_width(), "height": pim.get_height(),
				"parallax": factors.get(pn, null)}
		_write_json(out_dir + "/pack/painted.json", painted_json)
		print("PAINTED: %d images (4 layers + %d pieces)" % [painted.size(), painted.size() - 4])
	var packed: Dictionary = _pack(art, sprite_names)
	var atlas: Image = packed.image
	atlas.save_png(out_dir + "/pack/atlas.png")
	for n in sprite_names:
		(art[n] as Image).save_png(out_dir + "/pack/singles/%s.png" % n)
	_write_json(out_dir + "/pack/atlas.json", _atlas_json(packed))
	_write_json(out_dir + "/pack/animations.json", _animations(names))
	_write_preview(out_dir + "/preview.png", art, sprite_names)
	_write_text(out_dir + "/pack/LICENSE.txt", _license())
	_write_text(out_dir + "/pack/README.txt", _readme(names, packed))
	if is_ruins:
		_copy_unity(out_dir + "/pack/unity")
	_zip(out_dir + "/pack", out_dir + "/" + pack_slug + ".zip")
	print("PACKED: %d images, atlas %dx%d, fill %.1f%%" % [names.size(), atlas.get_width(), atlas.get_height(), packed.fill])
	quit(0)


# ---------- QA ----------
func _flag(sev: String, file: String, msg: String) -> void:
	issues.append({"severity": sev, "file": file, "message": msg})


func _run_qa(art: Dictionary, names: Array) -> Dictionary:
	var checks := 0
	var groups := {}
	var re := RegEx.new()
	re.compile(SAFE)
	for n in names:
		var im: Image = art[n]
		var f: String = n + ".png"
		# safe name
		checks += 1
		if re.search(n) == null or n != String(n).to_lower() or ".." in n:
			_flag("error", f, "unsafe name")
		# size limit
		checks += 1
		if im.get_width() > MAX_SIDE or im.get_height() > MAX_SIDE:
			_flag("error", f, "side over %d px" % MAX_SIDE)
		# alpha
		checks += 1
		var transparent := 0
		var opaque := 0
		var halo := 0
		for y in range(im.get_height()):
			for x in range(im.get_width()):
				var a: float = im.get_pixel(x, y).a
				if a == 0.0:
					transparent += 1
				elif a == 1.0:
					opaque += 1
				else:
					halo += 1
		var is_tile: bool = n.begins_with("tile_")
		# wide background layers and the water shimmer are flat scenes, not cut-out sprites
		var is_flat: bool = n.begins_with("bg_") or n.begins_with("amb_shimmer")
		# the light shaft is a soft additive overlay: it is drawn with partial alpha
		# on purpose, so "no opaque pixel" is not empty for it
		if n == "fx_light_shaft":
			if transparent == im.get_width() * im.get_height():
				_flag("error", f, "empty image")
		elif is_tile:
			if transparent > 0 or halo > 0:
				_flag("error", f, "tile must be fully opaque")
		elif is_flat:
			if opaque == 0:
				_flag("error", f, "empty image")
		else:
			if opaque == 0:
				_flag("error", f, "empty image")
			if float(transparent) / float(im.get_width() * im.get_height()) < 0.01:
				_flag("error", f, "sprite has no see-through background")
			# halo check: pixel-art must have only 0 or 1 alpha
			checks += 1
			if halo > 0:
				_flag("warning", f, "%d half-transparent pixels (soft edge)" % halo)
		# tile seam
		if is_tile:
			checks += 1
			var score: float = _seam_score(im)
			if score < 50.0:
				_flag("warning", f, "seam score %.1f (below 50)" % score)
		# frame group
		var m: RegExMatch = _frame_re().search(n)
		if m:
			var g: String = m.get_string(1)
			if not groups.has(g):
				groups[g] = []
			groups[g].append(im.get_size())
	for g in groups.keys():
		checks += 1
		var first: Vector2i = groups[g][0]
		for s in groups[g]:
			if s != first:
				_flag("error", g, "frames in this animation differ in size")
				break
	var errs := 0
	var warns := 0
	for i in issues:
		if i.severity == "error":
			errs += 1
		else:
			warns += 1
	return {"checks": checks, "errors": errs, "warnings": warns, "issues": issues}


func _frame_re() -> RegEx:
	var r := RegEx.new()
	r.compile("^(.+)_(\\d\\d)$")
	return r


## 100 = the wrap-around joint looks like any other neighbouring columns/rows.
func _seam_score(im: Image) -> float:
	var w: int = im.get_width()
	var h: int = im.get_height()
	var inner := 0.0
	var inner_n := 0
	var edge := 0.0
	var edge_n := 0
	for y in range(h):
		for x in range(w):
			var c: Color = im.get_pixel(x, y)
			var r: Color = im.get_pixel((x + 1) % w, y)
			var d: Color = im.get_pixel(x, (y + 1) % h)
			var dr: float = abs(c.r - r.r) + abs(c.g - r.g) + abs(c.b - r.b)
			var dd: float = abs(c.r - d.r) + abs(c.g - d.g) + abs(c.b - d.b)
			if x == w - 1:
				edge += dr
				edge_n += 1
			else:
				inner += dr
				inner_n += 1
			if y == h - 1:
				edge += dd
				edge_n += 1
			else:
				inner += dd
				inner_n += 1
	var inner_avg: float = inner / max(1, inner_n)
	var edge_avg: float = edge / max(1, edge_n)
	# Score 100 = join is as smooth as the inside. 50 = join is twice as rough.
	# A 16 px tile has few edge samples, so we only warn at 2x or worse (score < 50).
	if edge_avg <= inner_avg or edge_avg <= 0.0001:
		return 100.0
	return clamp(100.0 * inner_avg / edge_avg, 0.0, 100.0)


# ---------- trim + pack (shelf packing, tallest first) ----------
func _pack(art: Dictionary, names: Array) -> Dictionary:
	var items: Array = []
	for n in names:
		var im: Image = art[n]
		var used: Rect2i = im.get_used_rect()
		# terrain pieces keep their full canvas so grid alignment survives trim
		if n.begins_with("tile_") or n.begins_with("world_") or n.begins_with("twilight_") or n.begins_with("sunlit_"):
			used = Rect2i(0, 0, im.get_width(), im.get_height())
		items.append({"name": n, "rect": used, "src": im.get_size(), "img": im.get_region(used)})
	items.sort_custom(func(a, b): return a.rect.size.y > b.rect.size.y or (a.rect.size.y == b.rect.size.y and a.name < b.name))
	var x := PAD
	var y := PAD
	var row_h := 0
	var placed: Array = []
	for it in items:
		var sz: Vector2i = it.rect.size
		if x + sz.x + PAD > ATLAS_W:
			x = PAD
			y += row_h + PAD
			row_h = 0
		it["pos"] = Vector2i(x, y)
		x += sz.x + PAD
		row_h = max(row_h, sz.y)
		placed.append(it)
	var atlas_h: int = 1 << int(ceil(log(float(y + row_h + PAD)) / log(2.0)))
	var atlas: Image = Draw.make(ATLAS_W, atlas_h)
	var used_area := 0
	for it in placed:
		atlas.blit_rect(it.img, Rect2i(Vector2i.ZERO, it.rect.size), it.pos)
		used_area += it.rect.size.x * it.rect.size.y
	return {"image": atlas, "items": placed, "fill": 100.0 * used_area / float(ATLAS_W * atlas_h)}


func _atlas_json(packed: Dictionary) -> Dictionary:
	var frames := {}
	var sorted: Array = packed.items.duplicate()
	sorted.sort_custom(func(a, b): return a.name < b.name)
	for it in sorted:
		var r: Rect2i = it.rect
		frames[it.name] = {
			"frame": {"x": it.pos.x, "y": it.pos.y, "w": r.size.x, "h": r.size.y},
			"spriteSourceSize": {"x": r.position.x, "y": r.position.y, "w": r.size.x, "h": r.size.y},
			"sourceSize": {"w": it.src.x, "h": it.src.y},
			"trimmed": r.size != it.src,
		}
	var a: Image = packed.image
	return {"meta": {"app": "Ghost Pack Maker", "pack": pack_name, "version": PACK_VERSION, "image": "atlas.png",
		"size": {"w": a.get_width(), "h": a.get_height()}, "scale": "1", "filter": "nearest"}, "frames": frames}


func _animations(names: Array) -> Dictionary:
	var anims := {}
	for n in names:
		var m: RegExMatch = _frame_re().search(n)
		if m == null:
			continue
		var g: String = m.get_string(1)
		var fps: int = FPS.get(g, 0)
		if g.begins_with("enemy_"):
			fps = 1 if g.ends_with("_hurt") else (10 if g.ends_with("_attack") else 8)
		if fps == 0:
			continue
		var one_shot: bool = g in ONE_SHOT_ANIMATIONS or g.ends_with("_death")
		if not anims.has(g):
			anims[g] = {"fps": fps, "loop": not one_shot, "frames": []}
		anims[g].frames.append(n)
	return anims


# ---------- files ----------
func _write_json(path: String, data: Variant) -> void:
	_write_text(path, JSON.stringify(data, "  "))


func _write_text(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _write_preview(path: String, art: Dictionary, names: Array) -> void:
	# Background scenes are not sprites: they ship as layers, so the preview
	# grid sizes its cells from the sprites only (else a 640px layer makes a
	# 247-megapixel sheet that nothing can open).
	# Wide overlays (the 240px light shaft) also stay out of the grid: one big
	# image would size every cell to 968px and make a 247-megapixel sheet.
	# They still ship in the atlas, the zip and singles/.
	var sprite_names: Array = []
	for n in names:
		if String(n).begins_with("bg_"):
			continue
		var im: Image = art[n]
		if maxi(im.get_width(), im.get_height()) > 64:
			continue
		sprite_names.append(n)
	if sprite_names.size() > 0:
		names = sprite_names
	var scale := 4
	var cols := 6
	var rows: int = int(ceil(names.size() / float(cols)))
	# Cell fits the LARGEST sprite so 32px characters get the same 4x zoom as 16px tiles.
	var max_side := 16
	for n in names:
		var im: Image = art[n]
		max_side = maxi(max_side, maxi(im.get_width(), im.get_height()))
	var cell: int = max_side * scale + 8
	var pv: Image = Draw.make(cols * cell, rows * cell)
	pv.fill(Color("f4efe4"))
	for i in range(names.size()):
		var cx: int = (i % cols) * cell
		var cy: int = (i / cols) * cell
		# checkerboard so see-through areas are visible
		for yy in range(cell - 4):
			for xx in range(cell - 4):
				var dark: bool = ((xx / 8) + (yy / 8)) % 2 == 0
				pv.set_pixel(cx + 2 + xx, cy + 2 + yy, Color("d9d3c4") if dark else Color("ebe6d9"))
		var src: Image = art[names[i]]
		var big: Image = src.duplicate()
		var bw: int = src.get_width() * scale
		var bh: int = src.get_height() * scale
		big.resize(bw, bh, Image.INTERPOLATE_NEAREST)
		# centre the sprite in its cell, bottom-aligned like it would stand on ground
		var ox: int = cx + 4 + (cell - 8 - bw) / 2
		var oy: int = cy + 4 + (cell - 8 - bh)
		pv.blend_rect(big, Rect2i(0, 0, bw, bh), Vector2i(ox, oy))
	pv.save_png(path)


func _zip(dir: String, zip_path: String) -> void:
	var z := ZIPPacker.new()
	z.open(zip_path)
	_zip_dir(z, dir, "")
	z.close()


func _zip_dir(z: ZIPPacker, dir: String, rel: String) -> void:
	for f in DirAccess.get_files_at(dir):
		z.start_file(rel + f)
		z.write_file(FileAccess.get_file_as_bytes(dir + "/" + f))
		z.close_file()
	for d in DirAccess.get_directories_at(dir):
		_zip_dir(z, dir + "/" + d, rel + d + "/")


## Copies the repo's unity/ folder (importer script + README) into the pack,
## so buyers get the Unity path without leaving the zip.
func _copy_unity(dest: String) -> void:
	var src: String = ProjectSettings.globalize_path("res://").path_join("../unity").simplify_path()
	DirAccess.make_dir_recursive_absolute(dest + "/Editor")
	for rel in ["README.md", "Editor/MossboundImporter.cs"]:
		var bytes := FileAccess.get_file_as_bytes(src + "/" + rel)
		if bytes.is_empty():
			push_error("unity file missing: " + src + "/" + rel)
			quit(1)
			return
		var f := FileAccess.open(dest + "/" + rel, FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()


func _license() -> String:
	return "%s v%s\nMade by Ghost (Paul Bernard) with Ghost Code.\nAll art is original and drawn by code, not copied from any game or artist.\nYou may use it in personal and commercial games. You may not resell or redistribute the files as an asset pack.\n" % [pack_name, PACK_VERSION]


func _readme(names: Array, _packed: Dictionary) -> String:
	var usage := "Use animations.json for frame names and speeds (crab_walk 8 fps, coin_spin 10 fps)."
	if is_ruins:
		usage = "Backgrounds: layers/ holds wide parallax scenes (640x360) plus foreground strips; layers.json gives each layer's scroll factor (far 0.1, mid 0.3, near 0.6, foreground 1.15). Draw them behind the play layer, repeating horizontally. Place ground_left, ground_middle and ground_right side by side; repeat the middle to extend a ledge. Use the platform pieces the same way. Stack pillar pieces and add decorations on a separate layer. Set up collision shapes yourself. Use animations.json for the wanderer and the sentry, wisp and bruiser enemies. Enemy idle, run and attack have four frames each; hurt has one pose. Fight animations are art only; add combat and collisions in your game. Two art styles ship: the pixel set above, and a soft painted set in layers/painted/ with painted.json (same parallax factors: far 0.1, mid 0.3, near 0.6, foreground 1.15) plus tree, bush, root and glow pieces. Mix them or pick one style. Unity: the unity/ folder holds an editor import script and its own README (Unity 2021.3 LTS+). It slices the atlas and builds animation clips for you. It has NOT been run inside a Unity editor by us; if it fails on your version, drag in singles/ PNGs and set Filter Mode to Point."
	var sizes := "16x16 px terrain and 32x32 px character frames" if is_ruins else "16x16 px"
	return "%s v%s\n\n%d images, %s, one atlas (atlas.png + atlas.json).\n\nSetup in 3 steps (Godot 4):\n1. Copy this folder into your project.\n2. For sharp pixels, open Project > Project Settings > Rendering > Textures and set Canvas Textures > Default Texture Filter to Nearest. (Or select one node and set CanvasItem > Texture > Filter to Nearest.)\n3. %s\n\nFolder singles/ has every image on its own. The atlas JSON includes trimmed frame positions and original sizes.\n" % [pack_name, PACK_VERSION, names.size(), sizes, usage]
