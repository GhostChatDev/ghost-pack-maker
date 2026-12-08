extends SceneTree
## Regression tests for review findings: the win chime must play after the
## killing swing (phase changes in input, not in the step block), and F9 load
## or R restart must not read as damage on the next frame.
const GameState = preload("res://game/state.gd")

var fails := 0
var checks := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("ok - " + label)
	else:
		fails += 1
		print("FAIL - " + label)


func _key(action: String) -> InputEventKey:
	var ev: InputEventKey = InputMap.action_get_events(action)[0].duplicate()
	ev.pressed = true
	ev.echo = false
	return ev


var m: Node2D
var ran := false
var saved_backup: PackedByteArray = PackedByteArray()
var had_save := false


## The test writes to the real save path, so back the player's save up first
## and put it back (or delete the test's file) when the test ends.
func _backup_save(path: String) -> void:
	had_save = FileAccess.file_exists(path)
	if had_save:
		saved_backup = FileAccess.get_file_as_bytes(path)


func _restore_save(path: String) -> void:
	if had_save:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(saved_backup)
		f.close()
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _initialize() -> void:
	m = load("res://game/main.gd").new()
	root.add_child(m) # real tree entry so audio players can play


func _process(_delta: float) -> bool:
	if ran:
		return true
	ran = true
	m.s.dismiss_story()
	_backup_save(m.SAVE_PATH)

	# Finding 2: save at 2 HP, drop to... raise to 5 HP, load back to 2 HP.
	m.s.player_hp = 2
	check(m.s.save_to(m.SAVE_PATH), "save works")
	m.s.player_hp = 5
	m.last_hp = 5
	m._unhandled_input(_key("load_game"))
	check(m.s.player_hp == 2, "load restored 2 HP")
	check(m.last_hp == m.s.player_hp, "load syncs last_hp (no fake damage)")
	# One dt must clear the fixed step (1/60 = 0.01667) or the world never steps
	# and this regression check could never fail. 1/30 runs the step block.
	m._process(1.0 / 30.0)
	check(not m.players["hurt"].playing, "no hurt sound after load")

	# Restart must sync last_hp too.
	m.s.player_hp = 1
	m.s.phase = "dead"
	m._unhandled_input(_key("restart"))
	check(m.last_hp == m.s.player_hp, "restart syncs last_hp")

	# Finding 1: killing swing sets phase to win inside input; chime must fire.
	m.s.dismiss_story()
	m.s.zone = GameState.BOSS_ZONE
	m.s.player_x = GameState.BOSS_X - 30.0
	m.s.lantern_on = false
	m.s.boss_hp = 1
	m._unhandled_input(_key("swing"))
	check(m.s.phase == "win", "killing swing wins")
	m._process(0.016)
	check(m.players["win"].playing, "win chime plays after the killing swing")

	_restore_save(m.SAVE_PATH)
	check((not had_save and not FileAccess.file_exists(m.SAVE_PATH))
		or (had_save and FileAccess.get_file_as_bytes(m.SAVE_PATH) == saved_backup),
		"test leaves the player's save untouched")

	print("MAIN FEEDBACK: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
	return true
