extends SceneTree
## Run: godot --headless --path godot --script res://tools/verify_pack.gd -- <zip file>
## Opens the finished zip like a buyer would. Exit code 1 if anything is wrong.

var problems: Array = []
var checks := 0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var zip_path: String = args[0] if args.size() > 0 else "out/tidepool-town.zip"
	var z := ZIPReader.new()
	if z.open(zip_path) != OK:
		print("VERIFY FAIL: cannot open zip ", zip_path)
		quit(1)
		return
	var files: PackedStringArray = z.get_files()
	for need in ["atlas.png", "atlas.json", "animations.json", "LICENSE.txt", "README.txt"]:
		_check(need in files, "missing file " + need)

	if "README.txt" in files:
		var readme: String = z.read_file("README.txt").get_string_from_utf8()
		_check("Default Texture Filter" in readme and "CanvasItem" in readme, "README.txt must name the Godot 4 filter settings")
		_check(not ("Import atlas.png" in readme), "README.txt still tells buyers to set a filter at import (Godot 4 has no such option)")

	var atlas := Image.new()
	_check(atlas.load_png_from_buffer(z.read_file("atlas.png")) == OK, "atlas.png does not open")
	var aj: Variant = JSON.parse_string(z.read_file("atlas.json").get_string_from_utf8())
	_check(aj is Dictionary, "atlas.json is not valid JSON")
	var anims: Variant = JSON.parse_string(z.read_file("animations.json").get_string_from_utf8())
	_check(anims is Dictionary, "animations.json is not valid JSON")
	if problems.is_empty():
		var size: Dictionary = aj.meta.size
		_check(int(size.w) == atlas.get_width() and int(size.h) == atlas.get_height(), "atlas size in JSON does not match the picture")
		var rects: Array = []
		for name in aj.frames.keys():
			var fr: Dictionary = aj.frames[name].frame
			var r := Rect2i(int(fr.x), int(fr.y), int(fr.w), int(fr.h))
			_check(Rect2i(Vector2i.ZERO, atlas.get_size()).encloses(r), name + " is outside the atlas")
			_check(("singles/" + name + ".png") in files, name + " has no single file")
			# a frame must not be empty
			var part: Image = atlas.get_region(r)
			_check(part.get_used_rect().size.x > 0, name + " is empty in the atlas")
			for other in rects:
				_check(not r.intersects(other), name + " overlaps another frame")
			rects.append(r)
		for a in anims.keys():
			for fname in anims[a].frames:
				_check(aj.frames.has(fname), "animation %s uses unknown frame %s" % [a, fname])
	z.close()
	if problems.is_empty():
		print("VERIFY OK: %d checks passed, %d files in zip" % [checks, files.size()])
		quit(0)
	else:
		for p in problems:
			print("VERIFY FAIL: ", p)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		problems.append(msg)
