extends Node
class_name KnockbackSquashComponent
## Layer 03 (Pure-White Hit Flash Driver) + Layer 04 (Exponential Knockback + Elastic Squash + Optional Return-to-Home)
## Attach as a child of any CharacterBody2D enemy or training dummy.

const DEFAULT_FLASH_CODE := """shader_type canvas_item;
render_mode unshaded;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash_amount);
}
"""

@export var visual_node: Node2D
@export var flash_shader: Shader
@export var gravity: float = 2000.0
@export var max_fall_speed: float = 980.0
@export var floor_damping: float = 9.5
@export var air_damping: float = 3.2
@export var enable_flash: bool = true
@export var enable_knockback_squash: bool = true
@export var return_to_home: bool = true
@export var return_delay: float = 0.55
@export var return_speed: float = 220.0
@export var reduced_motion: bool = false

var _body: CharacterBody2D
var _home := Vector2.ZERO
var _flash_mat := ShaderMaterial.new()
var _flash_tween: Tween
var _squash_tween: Tween
var _return_timer: float = 0.0
var _stun_timer: float = 0.0


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	if _body:
		_home = _body.global_position
	if flash_shader:
		_flash_mat.shader = flash_shader
	else:
		var s := Shader.new()
		s.code = DEFAULT_FLASH_CODE
		_flash_mat.shader = s
	if visual_node:
		visual_node.material = _flash_mat


func apply_hit(hit_dir: int, impulse: Vector2, is_heavy: bool = false, stun_sec: float = 0.22) -> void:
	_return_timer = return_delay
	_stun_timer = maxf(_stun_timer, stun_sec)

	# Layer 03: Pure-white hit flash (holds 1.0 white through hit-stop, then fades cleanly)
	if enable_flash and visual_node:
		if _flash_tween and _flash_tween.is_valid():
			_flash_tween.kill()
		_flash_mat.set_shader_parameter("flash_amount", 0.18 if reduced_motion else 1.0)
		_flash_tween = create_tween()
		_flash_tween.tween_property(_flash_mat, "shader_parameter/flash_amount", 0.0, 0.16 if is_heavy else 0.12)

	# Layer 04: Strong knockback + exaggerated elastic squash & stretch
	if enable_knockback_squash and _body:
		_body.velocity = impulse
		if visual_node and not reduced_motion:
			if _squash_tween and _squash_tween.is_valid():
				_squash_tween.kill()
			var dir := hit_dir if hit_dir != 0 else (1 if impulse.x >= 0.0 else -1)
			visual_node.scale = Vector2(1.46, 0.58) if is_heavy else Vector2(1.36, 0.68)
			visual_node.rotation = deg_to_rad((22.0 if is_heavy else 14.0) * dir)
			_squash_tween = create_tween().set_parallel(true)
			_squash_tween.tween_property(visual_node, "scale", Vector2.ONE, 0.42 if is_heavy else 0.36).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			_squash_tween.tween_property(visual_node, "rotation", 0.0, 0.42 if is_heavy else 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func step_physics(delta: float) -> void:
	if _body == null:
		return
	_stun_timer = maxf(0.0, _stun_timer - delta)
	var damp := floor_damping if _body.is_on_floor() else air_damping
	_body.velocity.x = lerpf(_body.velocity.x, 0.0, minf(1.0, damp * delta))
	if absf(_body.velocity.x) < 4.0:
		_body.velocity.x = 0.0

	# Smooth return-to-home once knockback & stun finish (great for training dummies & arena foes)
	if return_to_home and _body.is_on_floor() and _stun_timer <= 0.0:
		if _return_timer > 0.0:
			_return_timer = maxf(0.0, _return_timer - delta)
		else:
			var dx := _home.x - _body.global_position.x
			if absf(dx) > 4.0:
				var desired := signf(dx) * minf(return_speed, absf(dx) * 6.0)
				_body.velocity.x = move_toward(_body.velocity.x, desired, 960.0 * delta)
				if visual_node and not (_squash_tween and _squash_tween.is_valid()):
					visual_node.rotation = lerpf(visual_node.rotation, deg_to_rad(5.0 * signf(dx)), minf(1.0, delta * 10.0))
			else:
				_body.global_position.x = _home.x
				_body.velocity.x = 0.0
				if visual_node and not (_squash_tween and _squash_tween.is_valid()):
					visual_node.rotation = lerpf(visual_node.rotation, 0.0, minf(1.0, delta * 14.0))

	_body.velocity.y = minf(_body.velocity.y + gravity * delta, max_fall_speed)
	_body.move_and_slide()
	if _body.is_on_wall():
		_body.velocity.x = 0.0
