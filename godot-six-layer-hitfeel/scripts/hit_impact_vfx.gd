extends Node2D
class_name HitImpactVfx
## Layer 05: Dual-Tone Chromatic Shockwave Ring + Multi-Ray Star Flash + Directional Sparks + Parabolic Crit Numbers
## Pure procedural Godot 4 Node2D — zero texture or font assets required.

static var reduced_motion: bool = false

var _age: float = 0.0
var _duration: float = 0.30
var _facing: int = 1
var _tier: String = "medium"
var _is_crit: bool = false
var _ring_radius: float = 165.0
var _primary_color := Color(1.0, 0.88, 0.42, 1.0)
var _secondary_color := Color(0.40, 0.94, 0.92, 1.0)


static func spawn(
	parent: Node,
	world_pos: Vector2,
	facing: int,
	tier: String = "medium",
	damage: int = 0,
	is_crit: bool = false,
	crit_tag: String = "CRITICAL",
	primary_color: Color = Color(1.0, 0.88, 0.42, 1.0),
	secondary_color: Color = Color(0.40, 0.94, 0.92, 1.0)
) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := HitImpactVfx.new()
	fx.global_position = world_pos
	fx.z_index = 28
	fx._facing = facing if facing != 0 else 1
	fx._tier = tier
	fx._is_crit = is_crit
	fx._primary_color = primary_color
	fx._secondary_color = secondary_color
	if is_crit or tier == "large":
		fx._duration = 0.36
		fx._ring_radius = 245.0
	elif tier == "medium":
		fx._duration = 0.28
		fx._ring_radius = 165.0
	else:
		fx._duration = 0.22
		fx._ring_radius = 115.0
	parent.add_child(fx)
	fx._spawn_sparks()
	if damage > 0:
		fx._spawn_damage_pop(damage, crit_tag)


func _spawn_sparks() -> void:
	if reduced_motion:
		return
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 0.96
	sparks.amount = 32 if (_tier == "large" or _is_crit) else (20 if _tier == "medium" else 13)
	sparks.lifetime = 0.36 if (_tier == "large" or _is_crit) else 0.26
	sparks.direction = Vector2(_facing * 0.92, -0.42)
	sparks.spread = 82.0 if (_tier == "large" or _is_crit) else 58.0
	sparks.gravity = Vector2(0.0, 560.0)
	sparks.initial_velocity_min = 190.0
	sparks.initial_velocity_max = 520.0 if (_tier == "large" or _is_crit) else 360.0
	sparks.scale_amount_min = 3.0
	sparks.scale_amount_max = 7.2 if (_tier == "large" or _is_crit) else 5.2
	sparks.color = _primary_color if (_tier == "large" or _is_crit) else Color(0.92, 0.99, 0.96, 0.96)
	add_child(sparks)
	sparks.emitting = true

	var embers := CPUParticles2D.new()
	embers.one_shot = true
	embers.explosiveness = 0.92
	embers.amount = 16 if (_tier == "large" or _is_crit) else 9
	embers.lifetime = 0.42
	embers.direction = Vector2(-_facing * 0.4, -1.0)
	embers.spread = 140.0
	embers.gravity = Vector2(0.0, 260.0)
	embers.initial_velocity_min = 90.0
	embers.initial_velocity_max = 260.0
	embers.scale_amount_min = 2.0
	embers.scale_amount_max = 4.2
	embers.color = _secondary_color
	add_child(embers)
	embers.emitting = true


func _spawn_damage_pop(damage: int, crit_tag: String) -> void:
	var holder := Node2D.new()
	holder.position = Vector2(randf_range(-16.0, 16.0), -46.0)
	holder.z_index = 30
	add_child(holder)

	var big := _is_crit or _tier == "large"
	if big and not crit_tag.is_empty():
		var tag := Label.new()
		tag.text = crit_tag
		tag.position = Vector2(-34.0, -34.0)
		tag.add_theme_font_size_override("font_size", 15)
		tag.add_theme_color_override("font_color", Color(1.0, 0.56, 0.24, 1.0))
		tag.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 0.96))
		tag.add_theme_constant_override("outline_size", 4)
		holder.add_child(tag)

	var lbl := Label.new()
	lbl.text = str(damage)
	lbl.position = Vector2(-24.0, -14.0)
	lbl.add_theme_font_size_override("font_size", 36 if big else (24 if _tier == "medium" else 20))
	lbl.add_theme_color_override("font_color", _primary_color if big else Color(0.98, 0.99, 0.96, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.10, 0.11, 0.96))
	lbl.add_theme_constant_override("outline_size", 6 if big else 4)
	holder.add_child(lbl)

	holder.scale = Vector2(0.35, 0.35)
	var drift_x := float(_facing) * randf_range(26.0, 58.0) + randf_range(-14.0, 14.0)
	var peak_y := -92.0 if big else -64.0
	var tw := holder.create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(holder, "scale", Vector2(1.22, 1.22) if big else Vector2(1.05, 1.05), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.16).set_delay(0.14)
	tw.tween_property(holder, "position:x", holder.position.x + drift_x, 0.56).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y + peak_y, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y + peak_y + 38.0, 0.34).set_delay(0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(holder, "modulate:a", 0.0, 0.22).set_delay(0.36)
	tw.chain().tween_callback(holder.queue_free)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _duration:
		queue_redraw()
		if _age >= 0.72:
			queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _age >= _duration:
		return
	var t := clampf(_age / _duration, 0.0, 1.0)
	var alpha := (1.0 - t * t) * (0.42 if reduced_motion else 1.0)
	var ease_t := 1.0 - pow(1.0 - t, 3.2)

	var rad := lerpf(18.0, _ring_radius, ease_t)
	var thick := lerpf(9.0 if (_is_crit or _tier == "large") else 6.0, 1.2, t)
	var outer_col := _primary_color if (_is_crit or _tier == "large") else Color(0.92, 0.98, 0.96, 1.0)
	outer_col.a = alpha * (0.84 if (_is_crit or _tier == "large") else 0.72)
	var chroma_col := _secondary_color
	chroma_col.a = alpha * 0.55

	draw_arc(Vector2(3.5 * _facing, 0.0), rad * 1.03, 0.0, TAU, 40, chroma_col, thick * 0.75, true)
	draw_arc(Vector2.ZERO, rad, 0.0, TAU, 40, outer_col, thick, true)

	if t < 0.55:
		var ft := t / 0.55
		var fa := (1.0 - ft * ft) * (0.45 if reduced_motion else 1.0)
		var main_len := lerpf(_ring_radius * 0.52, _ring_radius * 0.95, ft)
		var sub_len := main_len * 0.52
		var dir1 := Vector2(_facing * 0.90, -0.44).normalized()
		var dir2 := Vector2(-dir1.y, dir1.x)
		var dir3 := Vector2(_facing * 0.68, 0.73).normalized()
		draw_line(-dir1 * main_len, dir1 * main_len, Color(1.0, 0.99, 0.94, fa), lerpf(11.0, 1.5, ft), true)
		var sub_col := _secondary_color
		sub_col.a = fa * 0.88
		draw_line(-dir2 * sub_len, dir2 * sub_len, sub_col, lerpf(6.0, 1.0, ft), true)
		if _is_crit or _tier == "large":
			var accent := _primary_color
			accent.a = fa * 0.85
			draw_line(-dir3 * sub_len * 0.85, dir3 * sub_len * 0.85, accent, lerpf(5.0, 1.0, ft), true)
		draw_circle(Vector2.ZERO, lerpf(28.0 if (_is_crit or _tier == "large") else 18.0, 3.0, ft), Color(1.0, 0.98, 0.90, fa * 0.95))
