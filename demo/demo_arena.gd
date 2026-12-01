extends Node2D
## Standalone Six-Layer Hit-Feel Interactive Sandbox (Zero External Assets)
## Controls:
##   Space / X / Left-Click  -> Normal Strike (3-hit rhythm; every 3rd hit is a Crit Finisher!)
##   C / Right-Click         -> Heavy Crit Finisher
##   1..6                    -> Toggle each of the 6 layers on/off live
##   0                       -> Toggle ALL 6 layers off vs on (instant Before/After comparison)

const SAMPLE_RATE := 22050
const FLASH_SHADER_CODE := """shader_type canvas_item;
render_mode unshaded;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash_amount);
}
"""

var layers := {
	1: true, # Hit-Stop
	2: true, # Screen Shake + Kick + Zoom Punch
	3: true, # Pure-White Flash
	4: true, # Knockback + Elastic Squash & Return-to-Home
	5: true, # Shockwave + Sparks + Bouncy Numbers
	6: true, # 3-Layer Procedural SFX
}

var _hero_pos := Vector2(315, 365)
var _hero_lunge: float = 0.0
var _sword_angle: float = 0.65
var _slash_age: float = 99.0
var _slash_heavy := false

var _dummy_home := Vector2(590, 365)
var _dummy_pos := Vector2(590, 365)
var _dummy_vel := Vector2.ZERO
var _dummy_return_timer: float = 0.0
var _dummy_hp: int = 999
var _combo_step: int = 0

var _trauma: float = 0.0
var _kick := Vector2.ZERO
var _zoom_punch: float = 0.0
var _hit_stop_id: int = 0
var _last_usec: int = 0
var _sfx_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()

var _dummy_visual: Node2D
var _flash_mat := ShaderMaterial.new()
var _flash_tw: Tween
var _squash_tw: Tween
var _hud_label: Label
var _vfx_rings: Array[Dictionary] = []

@onready var _cam: Camera2D = $Camera2D


func _ready() -> void:
	_rng.randomize()
	_last_usec = Time.get_ticks_usec()

	var sh := Shader.new()
	sh.code = FLASH_SHADER_CODE
	_flash_mat.shader = sh

	_dummy_visual = Node2D.new()
	_dummy_visual.position = _dummy_pos
	_dummy_visual.material = _flash_mat
	_dummy_visual.draw.connect(_draw_dummy_body)
	add_child(_dummy_visual)

	var canvas := CanvasLayer.new()
	add_child(canvas)
	_hud_label = Label.new()
	_hud_label.position = Vector2(24, 18)
	_hud_label.add_theme_font_size_override("font_size", 16)
	_hud_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98))
	canvas.add_child(_hud_label)
	_refresh_hud()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_X:
				_combo_step = (_combo_step + 1) % 3
				_perform_strike(_combo_step == 0)
			KEY_C:
				_perform_strike(true)
			KEY_1: _toggle_layer(1)
			KEY_2: _toggle_layer(2)
			KEY_3: _toggle_layer(3)
			KEY_4: _toggle_layer(4)
			KEY_5: _toggle_layer(5)
			KEY_6: _toggle_layer(6)
			KEY_0:
				var any_on := false
				for v in layers.values():
					if v:
						any_on = true
				for k in layers.keys():
					layers[k] = not any_on
				_refresh_hud()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_combo_step = (_combo_step + 1) % 3
			_perform_strike(_combo_step == 0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_perform_strike(true)


func _toggle_layer(idx: int) -> void:
	layers[idx] = not layers[idx]
	_refresh_hud()


func _refresh_hud() -> void:
	var names := ["01 Hit-Stop", "02 Shake", "03 Flash", "04 Knockback+Squash", "05 VFX+Numbers", "06 3-Layer SFX"]
	var parts: Array[String] = []
	for i in range(6):
		parts.append("[%d] %s: %s" % [i + 1, names[i], "ON" if layers[i + 1] else "off"])
	_hud_label.text = "Six-Layer Hit-Feel Sandbox  |  Space/Click: Strike  |  C/Right-Click: Crit  |  0: Toggle All\n" + "   ".join(parts)


func _perform_strike(is_crit: bool) -> void:
	var dmg := _rng.randi_range(128, 168) if is_crit else _rng.randi_range(28, 44)
	_dummy_hp = maxi(1, _dummy_hp - dmg)
	_hero_lunge = 28.0 if is_crit else 16.0
	_sword_angle = -1.35 if _sword_angle > 0.0 else 0.72
	_slash_age = 0.0
	_slash_heavy = is_crit

	# Layer 01: Global Hit-Stop
	if layers[1]:
		_trigger_hit_stop(0.105 if is_crit else 0.055)

	# Layer 02: Trauma² Shake + Directional Kick + Zoom Punch
	if layers[2]:
		_trauma = minf(1.0, _trauma + (0.95 if is_crit else 0.56))
		_kick += Vector2(16.0 if is_crit else 8.0, -4.0)
		_zoom_punch = minf(0.08, _zoom_punch + (0.06 if is_crit else 0.028))

	# Layer 03: Pure-White Flash
	if layers[3]:
		if _flash_tw and _flash_tw.is_valid():
			_flash_tw.kill()
		_flash_mat.set_shader_parameter("flash_amount", 1.0)
		_flash_tw = create_tween()
		_flash_tw.tween_property(_flash_mat, "shader_parameter/flash_amount", 0.0, 0.16 if is_crit else 0.12)

	# Layer 04: Knockback + Elastic Squash & Return-to-Home
	if layers[4]:
		_dummy_vel = Vector2(560.0 if is_crit else 310.0, -190.0 if is_crit else -65.0)
		_dummy_return_timer = 0.55
		if _squash_tw and _squash_tw.is_valid():
			_squash_tw.kill()
		_dummy_visual.scale = Vector2(1.46, 0.58) if is_crit else Vector2(1.34, 0.68)
		_dummy_visual.rotation = deg_to_rad(20.0 if is_crit else 12.0)
		_squash_tw = create_tween().set_parallel(true)
		_squash_tw.tween_property(_dummy_visual, "scale", Vector2.ONE, 0.42 if is_crit else 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_squash_tw.tween_property(_dummy_visual, "rotation", 0.0, 0.40 if is_crit else 0.32).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	# Layer 05: Shockwave Ring + Sparks + Parabolic Crit Numbers
	if layers[5]:
		var hit_pos := _dummy_pos + Vector2(-24, -46)
		_vfx_rings.append({"pos": hit_pos, "age": 0.0, "dur": 0.34 if is_crit else 0.24, "max_r": 230.0 if is_crit else 140.0, "crit": is_crit})
		_spawn_sparks(hit_pos, is_crit)
		_spawn_number(hit_pos, dmg, is_crit)

	# Layer 06: 3-Layer Procedural SFX
	if layers[6]:
		_play_layered_sfx(is_crit)


func _trigger_hit_stop(duration: float) -> void:
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	Engine.time_scale = 0.03
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := clampf(float(now - _last_usec) / 1000000.0, 0.0, 0.05)
	_last_usec = now

	# Real-time camera trauma & zoom decay
	if _trauma > 0.0 or _kick.length_squared() > 0.01 or _zoom_punch > 0.0005:
		_trauma = maxf(0.0, _trauma - 2.35 * real_dt)
		_kick = _kick.lerp(Vector2.ZERO, minf(1.0, real_dt * 18.0))
		_zoom_punch = lerpf(_zoom_punch, 0.0, minf(1.0, real_dt * 15.0))
		var sq := _trauma * _trauma
		var t := float(now % 20000000) / 1000000.0
		_cam.offset = Vector2(sin(t * 95.0) * 34.0 * sq, sin(t * 130.0) * 24.0 * sq) + _kick
		_cam.zoom = Vector2.ONE * (1.0 + _zoom_punch)
	else:
		_cam.offset = Vector2.ZERO
		_cam.zoom = Vector2.ONE

	# Gameplay-time dummy knockback + return-to-home
	_hero_lunge = lerpf(_hero_lunge, 0.0, minf(1.0, delta * 14.0))
	_slash_age += delta
	_dummy_vel.y += 1400.0 * delta
	_dummy_pos += _dummy_vel * delta
	if _dummy_pos.y >= _dummy_home.y:
		_dummy_pos.y = _dummy_home.y
		_dummy_vel.y = 0.0
		_dummy_vel.x = lerpf(_dummy_vel.x, 0.0, minf(1.0, 9.5 * delta))
		if _dummy_return_timer > 0.0:
			_dummy_return_timer = maxf(0.0, _dummy_return_timer - delta)
		else:
			var dx := _dummy_home.x - _dummy_pos.x
			if absf(dx) > 2.0:
				_dummy_pos.x += signf(dx) * minf(220.0 * delta, absf(dx))
	_dummy_pos.x = clampf(_dummy_pos.x, 420.0, 860.0)
	_dummy_visual.position = _dummy_pos
	_dummy_visual.queue_redraw()

	for i in range(_vfx_rings.size() - 1, -1, -1):
		_vfx_rings[i].age += delta
		if _vfx_rings[i].age >= _vfx_rings[i].dur:
			_vfx_rings.remove_at(i)

	queue_redraw()


func _draw() -> void:
	# Background gradient + floor grid
	draw_rect(Rect2(0, 0, 960, 540), Color("#101322"))
	draw_circle(Vector2(760, 125), 54.0, Color(1.0, 0.96, 0.86, 0.92))
	draw_rect(Rect2(0, 365, 960, 175), Color("#171c2f"))
	draw_line(Vector2(0, 365), Vector2(960, 365), Color("#34446b"), 2.5)

	# Minimalist Hero (Geometric Knight + Flowing Scarf + Blade)
	var hp := _hero_pos + Vector2(_hero_lunge, 0)
	draw_circle(hp + Vector2(0, 2), 26.0, Color(0, 0, 0, 0.35))
	draw_polygon(PackedVector2Array([hp + Vector2(-12, -52), hp + Vector2(-68, -46), hp + Vector2(-56, -34), hp + Vector2(-10, -40)]), PackedColorArray([Color("#e63946")]))
	draw_rect(Rect2(hp + Vector2(-16, -54), Vector2(32, 50)), Color("#1d263b"))
	draw_rect(Rect2(hp + Vector2(-16, -24), Vector2(32, 6)), Color("#e63946"))
	draw_circle(hp + Vector2(0, -68), 18.0, Color("#1d263b"))
	draw_arc(hp + Vector2(4, -68), 11.0, -0.7, 0.7, 12, Color("#66fcf1"), 5.0, true)

	var hand := hp + Vector2(18, -36)
	var tip := hand + Vector2(cos(_sword_angle), sin(_sword_angle)) * 108.0
	draw_line(hand, tip, Color(0.92, 0.98, 1.0), 5.5, true)

	# Sweeping Slash Arc
	if _slash_age < 0.22:
		var t := _slash_age / 0.22
		var a := 1.0 - t * t
		var r := 148.0 if _slash_heavy else 118.0
		var col := Color(1.0, 0.88, 0.42, a * 0.92) if _slash_heavy else Color(0.55, 0.96, 0.95, a * 0.88)
		draw_arc(hp + Vector2(22, -48), r, -1.25, 1.15, 28, col, lerpf(16.0 if _slash_heavy else 10.0, 2.0, t), true)

	# Shockwave Rings + Impact Stars
	for ring in _vfx_rings:
		var t: float = clampf(ring.age / ring.dur, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var rad := lerpf(18.0, ring.max_r, ease_t)
		var a := 1.0 - t * t
		draw_arc(ring.pos + Vector2(4, 0), rad * 1.03, 0, TAU, 36, Color(0.35, 0.95, 0.95, a * 0.55), lerpf(7.0, 1.2, t), true)
		draw_arc(ring.pos, rad, 0, TAU, 36, Color(1.0, 0.88, 0.45, a * 0.85) if ring.crit else Color(0.95, 0.98, 1.0, a * 0.75), lerpf(9.0 if ring.crit else 6.0, 1.2, t), true)
		if t < 0.5:
			var ft := t / 0.5
			var l := lerpf(55.0, 125.0 if ring.crit else 85.0, ft)
			draw_line(ring.pos + Vector2(-l, l * 0.4), ring.pos + Vector2(l, -l * 0.4), Color(1, 1, 1, 1.0 - ft), lerpf(10.0, 1.5, ft), true)


func _draw_dummy_body() -> void:
	# Cute Bouncy Coral Slime Cube (100% original demo target)
	_dummy_visual.draw_rect(Rect2(-42, -88, 84, 88), Color("#ff595e"), true)
	_dummy_visual.draw_rect(Rect2(-42, -88, 84, 88), Color("#ff924c"), false, 3.0)
	_dummy_visual.draw_circle(Vector2(-12, -52), 14.0, Color.WHITE)
	_dummy_visual.draw_circle(Vector2(-15, -52), 7.0, Color("#191d2e"))
	_dummy_visual.draw_circle(Vector2(-17, -55), 2.5, Color.WHITE)


func _spawn_sparks(pos: Vector2, is_crit: bool) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 30 if is_crit else 18
	p.lifetime = 0.35 if is_crit else 0.25
	p.direction = Vector2(0.9, -0.4)
	p.spread = 75.0
	p.gravity = Vector2(0, 560)
	p.initial_velocity_min = 180.0
	p.initial_velocity_max = 480.0 if is_crit else 330.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0 if is_crit else 5.0
	p.color = Color(1.0, 0.90, 0.42) if is_crit else Color(0.75, 0.98, 0.95)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.6).timeout.connect(p.queue_free)


func _spawn_number(pos: Vector2, dmg: int, is_crit: bool) -> void:
	var holder := Node2D.new()
	holder.position = pos + Vector2(0, -40)
	add_child(holder)
	if is_crit:
		var tag := Label.new()
		tag.text = "CRITICAL"
		tag.position = Vector2(-34, -32)
		tag.add_theme_font_size_override("font_size", 14)
		tag.add_theme_color_override("font_color", Color("#ff7b33"))
		holder.add_child(tag)
	var lbl := Label.new()
	lbl.text = str(dmg)
	lbl.position = Vector2(-22, -14)
	lbl.add_theme_font_size_override("font_size", 34 if is_crit else 22)
	lbl.add_theme_color_override("font_color", Color("#ffe047") if is_crit else Color.WHITE)
	holder.add_child(lbl)
	holder.scale = Vector2(0.35, 0.35)
	var tw := holder.create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector2(1.2, 1.2) if is_crit else Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y - (85.0 if is_crit else 58.0), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:x", holder.position.x + randf_range(24.0, 52.0), 0.5)
	tw.tween_property(holder, "modulate:a", 0.0, 0.22).set_delay(0.32)
	tw.chain().tween_callback(holder.queue_free)


func _play_layered_sfx(is_crit: bool) -> void:
	_play_wav(&"thump", -1.0 if is_crit else -3.0)
	_play_wav(&"crack", -1.5 if is_crit else -3.5)
	_play_wav(&"swish", -5.5)


func _play_wav(kind: StringName, vol_db: float) -> void:
	if not _sfx_cache.has(kind):
		_sfx_cache[kind] = _build_wav(kind)
	var p := AudioStreamPlayer.new()
	p.stream = _sfx_cache[kind]
	p.volume_db = vol_db
	p.pitch_scale = randf_range(0.88, 1.14)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _build_wav(kind: StringName) -> AudioStreamWAV:
	var dur := 0.16 if kind == &"thump" else 0.11
	var count := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var s := 0.0
		if kind == &"thump":
			phase += TAU * lerpf(150.0, 40.0, pow(t, 0.45)) / float(SAMPLE_RATE)
			s = tanh(sin(phase) * 1.9) * exp(-t * 11.5) * 0.9
		elif kind == &"crack":
			var w := _rng.randf_range(-1.0, 1.0)
			s = (w - prev * 0.72) * exp(-t * 28.0) * 0.85
			prev = w
		else:
			phase += TAU * lerpf(1500.0, 480.0, t * t) / float(SAMPLE_RATE)
			s = (sin(phase) * 0.2 + _rng.randf_range(-0.5, 0.5)) * pow(sin(t * PI), 1.3) * 0.5
		data.encode_s16(i * 2, clampi(roundi(s * 32767.0), -32768, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	return wav
