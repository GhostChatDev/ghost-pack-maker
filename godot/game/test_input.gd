extends SceneTree
## STEP 1 test: every action bound in the input map with at least one event,
## and main.gd never reads raw keys. Fails if an action is missing or empty.
## Run: godot --headless --path godot --script res://game/test_input.gd

const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "dodge",
	"interact", "lantern_on", "lantern_out", "lantern_toggle", "swing",
	"pause", "save_game", "load_game", "restart", "jump", "screenshot",
	"style_toggle"]

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	for a in ACTIONS:
		check(InputMap.has_action(a), "action bound: " + a)
		if InputMap.has_action(a):
			check(InputMap.action_get_events(a).size() > 0, "action has an event: " + a)
	# No hardcoded keys in the scene script: everything goes through actions.
	var f := FileAccess.open("res://game/main.gd", FileAccess.READ)
	check(f != null, "main.gd readable")
	if f != null:
		var src := f.get_as_text()
		f.close()
		check(not src.contains("KEY_"), "main.gd reads actions, not raw keycodes")
		check(not src.contains("keycode"), "main.gd has no keycode matching")
	print("INPUT TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
