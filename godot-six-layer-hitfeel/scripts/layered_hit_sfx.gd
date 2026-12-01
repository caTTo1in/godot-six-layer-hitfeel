extends Node
class_name LayeredHitSfx
## Layer 06: Zero-Asset 3-Layer Procedural Hit SFX (Thump + Crack + Swish + Optional Crit Chime)
## Synthesizes cached 16-bit PCM AudioStreamWAV streams in memory with per-layer pitch jitter.

const SAMPLE_RATE := 22050
static var _cache: Dictionary = {}


static func play_hit(host: Node, tier: String = "medium", is_crit: bool = false) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var boost_db := 2.5 if (tier == "large" or is_crit) else (0.5 if tier == "medium" else -1.5)
	play_layer(host, &"thump", -2.5 + boost_db, 0.11)
	play_layer(host, &"crack", -3.0 + boost_db, 0.13)
	play_layer(host, &"swish", -6.5 + boost_db * 0.5, 0.12)
	if is_crit or tier == "large":
		play_layer(host, &"crit_bell", -3.5, 0.07)


static func play_swing(host: Node, heavy: bool = false) -> void:
	play_layer(host, &"swing_heavy" if heavy else &"swing_light", -4.5 if heavy else -6.0, 0.08)


static func play_layer(host: Node, kind: StringName, volume_db: float = -4.0, pitch_jitter: float = 0.10) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var stream := _get_stream(kind)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	host.get_tree().root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func _get_stream(kind: StringName) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind]
	var wav: AudioStreamWAV
	match kind:
		&"thump":
			wav = _build_thump(0.17, 155.0, 38.0)
		&"crack":
			wav = _build_crack(0.11)
		&"swish":
			wav = _build_whoosh(0.12, 1650.0, 520.0, 0.55, 0.16)
		&"crit_bell":
			wav = _build_bell(0.34, 780.0, 1180.0, 0.72)
		&"swing_heavy":
			wav = _build_whoosh(0.20, 440.0, 115.0, 0.58, 0.44)
		_:
			wav = _build_whoosh(0.11, 600.0, 220.0, 0.38, 0.26)
	_cache[kind] = wav
	return wav


static func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(roundi(samples[i] * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


static func _build_thump(duration: float, f_start: float, f_end: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := exp(-t * 11.5) * minf(1.0, t * 140.0)
		var freq := lerpf(f_start, f_end, pow(t, 0.45))
		phase += TAU * freq / float(SAMPLE_RATE)
		buf[i] = clampf(tanh(sin(phase) * 1.95) * env * 0.92, -0.95, 0.95)
	return _make_wav(buf)


static func _build_crack(duration: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4099
	var prev := 0.0
	var mid_phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := exp(-t * 30.0)
		var white := rng.randf_range(-1.0, 1.0)
		var hp := white - prev * 0.72
		prev = white
		mid_phase += TAU * lerpf(620.0, 290.0, t) / float(SAMPLE_RATE)
		var body := sin(mid_phase) * exp(-t * 22.0) * 0.48
		buf[i] = clampf((hp * 0.78 + body) * env, -0.95, 0.95)
	return _make_wav(buf)


static func _build_whoosh(duration: float, f_start: float, f_end: float, noise_amt: float, tone_amt: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	var lp := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(f_start * 13.0)
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(sin(t * PI), 1.3) * (1.0 - t * 0.2)
		var freq := lerpf(f_start, f_end, t * t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.24 + 0.40 * (1.0 - t))
		buf[i] = clampf((lp * noise_amt + sin(phase) * tone_amt) * env, -0.95, 0.95)
	return _make_wav(buf)


static func _build_bell(duration: float, f1: float, f2: float, gain: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var attack := minf(1.0, t * 90.0)
		p1 += TAU * f1 / float(SAMPLE_RATE)
		p2 += TAU * f2 / float(SAMPLE_RATE)
		p3 += TAU * (f1 * 2.41) / float(SAMPLE_RATE)
		var s := (sin(p1) * 0.55 * exp(-t * 6.8) + sin(p2) * 0.30 * exp(-t * 11.0) + sin(p3) * 0.15 * exp(-t * 17.5)) * attack * gain
		buf[i] = clampf(s, -0.95, 0.95)
	return _make_wav(buf)
