extends RefCounted
## STEP 7: every sound is made in code here, no audio files in the repo.
## Pure sample math (testable headless); main.gd plays the streams.
## Rate and format are fixed so tests can check real sample counts.

const RATE := 22050


## One decaying sine tone: freq Hz, dur seconds. Used for lantern + chime.
static func tone(freq: float, dur: float, vol: float = 0.6) -> PackedFloat32Array:
	var n := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var env := 1.0 - float(i) / float(n) # linear fade-out
		out[i] = sin(TAU * freq * t) * env * vol
	return out


## Filtered noise burst: the swing whoosh. Seeded so tests are deterministic.
static func whoosh(dur: float, seed_value: int = 7, vol: float = 0.5) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n := int(RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var smooth := 0.0
	for i in range(n):
		var env := sin(PI * float(i) / float(n)) # rise then fall
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), 0.25) # low-pass
		out[i] = smooth * env * vol
	return out


## Two tones stacked: the win chime (a fifth apart).
static func chime() -> PackedFloat32Array:
	var a := tone(523.25, 0.5, 0.4)
	var b := tone(784.0, 0.5, 0.3)
	var out := PackedFloat32Array()
	out.resize(a.size())
	for i in range(a.size()):
		out[i] = a[i] + b[i]
	return out


## Hurt thud: a low tone that drops in pitch.
static func thud() -> PackedFloat32Array:
	var n := int(RATE * 0.2)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var f := lerpf(180.0, 60.0, float(i) / float(n))
		var env := 1.0 - float(i) / float(n)
		out[i] = sin(TAU * f * t) * env * 0.7
	return out


## All game sounds by name. Each is generated above; nothing is loaded.
static func all_sounds() -> Dictionary:
	return {
		"swing": whoosh(0.18),
		"lantern": tone(880.0, 0.08, 0.4),
		"hurt": thud(),
		"win": chime(),
	}


## Convert float samples to a playable 16-bit stream. Clamps to [-1, 1].
static func to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav
