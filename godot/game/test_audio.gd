extends SceneTree
## STEP 7 tests: every sound is generated in code, has real samples, stays
## inside [-1, 1], converts to a playable stream, and is deterministic.
## Run: godot --headless --path godot --script res://game/test_audio.gd
const Sfx = preload("res://game/audio.gd")

var failed := 0
var passed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + what)


func _init() -> void:
	var sounds: Dictionary = Sfx.all_sounds()
	for want in ["swing", "lantern", "hurt", "win"]:
		check(sounds.has(want), "sound '%s' exists" % want)
	for name in sounds:
		var s: PackedFloat32Array = sounds[name]
		check(s.size() > 0, "%s has samples" % name)
		var loud := false
		var inside := true
		for v in s:
			if absf(v) > 0.05:
				loud = true
			if absf(v) > 1.0:
				inside = false
		check(loud, "%s is audible (not silence)" % name)
		check(inside, "%s stays inside [-1, 1]" % name)
		var wav: AudioStreamWAV = Sfx.to_stream(s)
		check(wav.mix_rate == Sfx.RATE, "%s stream rate" % name)
		check(wav.data.size() == s.size() * 2, "%s stream is 16-bit mono" % name)
		check(wav.get_length() > 0.01, "%s stream has length" % name)

	# Lengths match the requested durations (rate * seconds).
	check(Sfx.tone(440.0, 0.5).size() == int(Sfx.RATE * 0.5), "tone length = rate * dur")
	# The whoosh is seeded: same seed, same samples, every run.
	var a := Sfx.whoosh(0.1, 7)
	var b := Sfx.whoosh(0.1, 7)
	var same := true
	for i in range(a.size()):
		if a[i] != b[i]:
			same = false
	check(same, "whoosh is deterministic for one seed")

	print("AUDIO TESTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
