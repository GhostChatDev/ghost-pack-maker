extends SceneTree
## Review fixes for the painted style, as tests that fail on the old code:
## 1) one great tree only, and the painted ground band lands on the slice floor
## 2) mist keeps its cyan colour over transparent pixels (source-over composite)
## Run: godot --headless --path godot --script res://game/test_painted_look.gd
const Main = preload("res://game/main.gd")
const ForestArt = preload("res://tools/forest_art.gd")
const Paint = preload("res://tools/paint.gd")
const Draw = preload("res://tools/draw.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	# Alignment: authored ground band (300) + offset must equal the floor (240),
	# so the great tree baked into the near scene stands on the same floor.
	var y: float = Main.painted_layer_y()
	check(is_equal_approx(float(ForestArt.GROUND) + y, Main.GROUND_Y), "painted ground band lands on the floor")
	check(is_equal_approx(y, -60.0), "painted scenes shift up by 60px")
	# One tree only: the near scene already carries it; main.gd must not draw the piece again.
	var f := FileAccess.open("res://game/main.gd", FileAccess.READ)
	check(f != null, "main.gd readable")
	if f != null:
		var src := f.get_as_text()
		f.close()
		check(not src.contains("paint_tree_big"), "no second screen-fixed tree in main.gd")
		check(src.contains("draw_rect(painted_floor_rect()"), "main.gd draws the painted floor fill")
		# T toggle goes through the input map (no raw key reads) and flips the style.
		check(src.contains("is_action_pressed(\"style_toggle\")"), "style toggle uses the input map action")
		check(src.contains("painted = not painted"), "style toggle flips the painted flag")
	# Floor fill: from the painted scene bottom down to the screen bottom,
	# so the old 328-360 sky gap (and the holes between bushes) cannot come back.
	var fr: Rect2 = Main.painted_floor_rect()
	check(is_equal_approx(fr.position.y, y + 360.0), "floor fill starts at the painted scene bottom")
	check(fr.position.y + fr.size.y >= 360.0, "painted mode covers the screen to y=360 (no sky gap)")
	# Mist over transparency keeps its colour (the old lerp came out half-black).
	var im := Draw.make(8, 48)
	var c := Color(0.55, 0.79, 0.90, 0.5)
	Paint.mist(im, 24, c)
	var p := im.get_pixel(4, 24)
	check(absf(p.a - 0.5) < 0.02, "mist alpha at band centre is 0.5 (got %.3f)" % p.a)
	check(p.g > 0.75 * c.g and p.b > 0.75 * c.b, "mist stays cyan over transparency (g=%.2f b=%.2f)" % [p.g, p.b])
	# Over an opaque pixel the result stays opaque.
	var im2 := Draw.make(8, 48)
	for yy in range(48):
		for xx in range(8):
			im2.set_pixel(xx, yy, Color(1, 1, 1, 1))
	Paint.mist(im2, 24, c)
	check(im2.get_pixel(4, 24).a > 0.99, "mist over opaque stays opaque")
	print("PAINTED LOOK TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
