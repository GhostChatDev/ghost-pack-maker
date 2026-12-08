extends SceneTree
## Review finding: the project had no window size or stretch mode, so the
## fixed 640x360 scene filled only the top-left of a default 1152x648 window.
## This test fails on the old project.godot (settings missing or wrong).
## Run: godot --headless --path godot --script res://game/test_display.gd

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	check(ProjectSettings.get_setting("display/window/size/viewport_width", 0) == 640,
		"viewport width is 640")
	check(ProjectSettings.get_setting("display/window/size/viewport_height", 0) == 360,
		"viewport height is 360")
	check(String(ProjectSettings.get_setting("display/window/stretch/mode", "disabled")) == "canvas_items",
		"stretch mode scales the scene with the window")
	check(String(ProjectSettings.get_setting("display/window/stretch/aspect", "")) == "keep",
		"aspect keeps the 16:9 shape")
	print("DISPLAY TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
