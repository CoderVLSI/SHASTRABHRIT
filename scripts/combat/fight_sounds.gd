class_name FightSounds
extends RefCounted
## Short sounds computed at first use, so that the fight needs no audio files.

const RATE := 22050

static var _cache := {}


static func get_sound(sound: String) -> AudioStreamWAV:
	if not _cache.has(sound):
		_cache[sound] = _make(sound)
	return _cache[sound]


static func _make(sound: String) -> AudioStreamWAV:
	var length: float = {"twang": 0.35, "thud": 0.3, "whoosh": 0.35, "ping": 0.9, "warn": 0.45, "burst": 0.8, "crack": 0.25, "wind": 1.1}.get(sound, 0.3)
	var count := int(length * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var random := RandomNumberGenerator.new()
	random.seed = hash(sound)
	var smooth := 0.0
	for i in count:
		var t := float(i) / RATE
		var left := 1.0 - t / length
		var noise := random.randf_range(-1.0, 1.0)
		var value := 0.0
		match sound:
			"twang":
				value = (sin(TAU * 196.0 * t) + 0.5 * sin(TAU * 393.0 * t) + 0.3 * sin(TAU * 590.0 * t)) * exp(-t * 14.0) * 0.5 + noise * exp(-t * 60.0) * 0.3
			"thud":
				value = sin(TAU * (90.0 - 120.0 * t) * t) * exp(-t * 14.0) * 0.9 + noise * exp(-t * 45.0) * 0.3
			"whoosh":
				smooth = lerpf(smooth, noise, 0.12)
				value = smooth * sin(PI * t / length) * 1.6
			"ping":
				# A low anklet-like tone that carries, for finding what cannot be seen.
				value = (sin(TAU * 523.0 * t) * 0.6 + sin(TAU * 787.0 * t) * 0.3 + sin(TAU * 1310.0 * t) * 0.12) * exp(-t * 5.0) * minf(1.0, t * 200.0) * 0.8
			"warn":
				value = sin(TAU * (150.0 + 60.0 * t) * t) * sin(PI * t / length) * 0.5 + sin(TAU * 75.0 * t) * sin(PI * t / length) * 0.3
			"burst":
				smooth = lerpf(smooth, noise, 0.25 * left + 0.02)
				value = smooth * exp(-t * 4.0) * 1.8 + sin(TAU * 60.0 * t) * exp(-t * 7.0) * 0.5
			"crack":
				value = noise * exp(-t * 35.0) * 0.9
			"wind":
				smooth = lerpf(smooth, noise, 0.06)
				value = smooth * sin(PI * t / length) * 2.4
		data.encode_s16(i * 2, int(clampf(value * minf(1.0, left * 12.0), -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
