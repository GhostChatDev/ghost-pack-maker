extends SceneTree
## Review fix: the foreground strip must be drawn 1:1, like the background
## layers. It checks two things: the art is 640x80 (the size the game draws),
## and main.gd draws it into a rect of exactly the art's size (no stretch).
const DepthArt = preload("res://tools/depth_art.gd")


func _init() -> void:
	var fails := 0
	var art: Dictionary = DepthArt.build()
	for b in ["sunken", "court"]:
		var im: Image = art["bg_%s_fore" % b]
		if im.get_size() != Vector2i(640, 80):
			print("FAIL: %s fore art is %s, game draws 640x80" % [b, im.get_size()])
			fails += 1
	# parse the draw call in main.gd: rect width/height must be 640 and 80
	var f := FileAccess.open("res://game/main.gd", FileAccess.READ)
	var src := f.get_as_text()
	var re := RegEx.new()
	re.compile("draw_texture_rect\\(depth_tex\\[fore\\], Rect2\\([^,]+, [^,]+, ([0-9.]+), ([0-9.]+)\\)")
	var found := 0
	for m in re.search_all(src):
		found += 1
		if m.get_string(1) != "640" or m.get_string(2) != "80":
			print("FAIL: fore drawn into %sx%s rect, stretched" % [m.get_string(1), m.get_string(2)])
			fails += 1
	if found == 0:
		print("FAIL: no fore draw call found in main.gd")
		fails += 1
	if fails == 0:
		print("FORE SCALE OK: art 640x80, drawn 1:1 (%d draw calls)" % found)
		quit(0)
	else:
		quit(1)
