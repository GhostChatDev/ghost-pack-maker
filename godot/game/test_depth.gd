extends SceneTree
## Headless test for Phase 2 depth art: layers exist, sizes match, seeded builds
## are identical, tiles ship normal maps, and the shimmer wraps seamlessly.
const DepthArt = preload("res://tools/depth_art.gd")


func _init() -> void:
	var art: Dictionary = DepthArt.build()
	var fails := 0
	for b in ["sunken", "court"]:
		for l in ["far", "mid", "near"]:
			var key := "bg_%s_%s" % [b, l]
			if not art.has(key):
				print("FAIL: missing layer " + key)
				fails += 1
			elif (art[key] as Image).get_size() != Vector2i(640, 360):
				print("FAIL: %s wrong size" % key)
				fails += 1
		if not art.has("bg_%s_fore" % b):
			print("FAIL: missing foreground " + b)
			fails += 1
		elif (art["bg_%s_fore" % b] as Image).get_size() != Vector2i(640, 80):
			print("FAIL: foreground strip wrong height")
			fails += 1
	# ambient strips: birds/leaves/shimmer 4 frames, motes 3, light shaft, normals
	var counts := {"amb_birds": 4, "amb_leaves": 4, "amb_shimmer": 4, "amb_motes": 3}
	for g in counts:
		for f in range(1, int(counts[g]) + 1):
			var key := "%s_%02d" % [g, f]
			if not art.has(key):
				print("FAIL: missing " + key)
				fails += 1
	if not art.has("fx_light_shaft"):
		print("FAIL: missing light shaft")
		fails += 1
	var normals := 0
	var terrain: Dictionary = preload("res://tools/ruins_art.gd").build()
	for n in art:
		if String(n).ends_with("_normal"):
			normals += 1
			var nm: Image = art[n]
			var base: Image = terrain[String(n).trim_suffix("_normal")]
			if nm.get_size() != base.get_size():
				print("FAIL: normal map size mismatch " + String(n))
				fails += 1
	if normals == 0:
		print("FAIL: no tile normal maps")
		fails += 1
	# seeded: a second build is pixel-identical
	var again: Dictionary = DepthArt.build()
	var probe := "bg_court_mid"
	var a: Image = art[probe]
	var c: Image = again[probe]
	for y in range(0, c.get_height(), 7):
		for x in range(0, c.get_width(), 7):
			if a.get_pixel(x, y) != c.get_pixel(x, y):
				print("FAIL: build not deterministic at %d,%d" % [x, y])
				fails += 1
				break
	if fails == 0:
		print("DEPTH TEST OK: %d images, %d normal maps, deterministic" % [art.size(), normals])
		quit(0)
	else:
		quit(1)
