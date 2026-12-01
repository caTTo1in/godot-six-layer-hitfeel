extends Node
class_name HitFeelController
## Layer 01 (Global Hit-Stop) + Layer 02 (Trauma² Screen Shake + Directional Kick + Zoom Punch)
## Zero external dependencies. Drop onto any Player or Arena node and wire `camera`.

# [trauma, hitstop_seconds, directional_kick_px, zoom_punch]
const TIERS := {
	"small": [0.36, 0.040, 5.0, 0.018],
	"medium": [0.62, 0.068, 9.0, 0.035],
	"large": [0.95, 0.105, 16.0, 0.062],
}

@export var camera: Camera2D
@export var max_shake_offset := Vector2(34.0, 24.0)
@export var trauma_decay: float = 2.35
@export var hit_stop_time_scale: float = 0.03
@export var enable_hit_stop: bool = true
@export var enable_screen_shake: bool = true
@export var reduced_motion: bool = false:
	set(value):
		reduced_motion = value
		if reduced_motion:
			reset_camera()

var _trauma: float = 0.0
var _kick := Vector2.ZERO
var _zoom_punch: float = 0.0
var _rest_offset := Vector2.ZERO
var _base_zoom := Vector2.ONE
var _base_zoom_captured := false
var _last_usec: int = 0
var _hit_stop_id: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if camera:
		_rest_offset = camera.offset
	_last_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func impact(tier: String = "medium", hit_dir: int = 0) -> void:
	var profile: Array = TIERS.get(tier, TIERS.medium)
	var trauma_add: float = float(profile[0])
	var stop_sec: float = float(profile[1])
	var kick_px: float = float(profile[2])
	var zoom_add: float = float(profile[3])

	if enable_hit_stop and stop_sec > 0.0:
		trigger_hit_stop(stop_sec)

	if enable_screen_shake and not reduced_motion:
		_capture_base_zoom()
		_trauma = minf(1.0, _trauma + trauma_add)
		_zoom_punch = minf(0.085, _zoom_punch + zoom_add)
		if hit_dir != 0:
			_kick += Vector2(float(hit_dir) * kick_px, -kick_px * 0.28)
			_kick = _kick.limit_length(24.0)


func trigger_hit_stop(duration: float) -> void:
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	Engine.time_scale = hit_stop_time_scale
	var tree := get_tree()
	if tree == null:
		Engine.time_scale = 1.0
		return
	# 4th arg ignore_time_scale = true ensures the timer advances in real wall-clock time.
	await tree.create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0


func reset_camera() -> void:
	_trauma = 0.0
	_kick = Vector2.ZERO
	_zoom_punch = 0.0
	if camera:
		camera.offset = _rest_offset
		if _base_zoom_captured:
			camera.zoom = _base_zoom


func _capture_base_zoom() -> void:
	if camera and not _base_zoom_captured:
		_base_zoom = camera.zoom
		_base_zoom_captured = true


func _process(_delta: float) -> void:
	if camera == null:
		return
	var now := Time.get_ticks_usec()
	var real_dt := clampf(float(now - _last_usec) / 1000000.0, 0.0, 0.05)
	_last_usec = now

	if _trauma <= 0.0 and _kick.length_squared() < 0.01 and _zoom_punch <= 0.0005:
		return

	_trauma = maxf(0.0, _trauma - trauma_decay * real_dt)
	_kick = _kick.lerp(Vector2.ZERO, minf(1.0, real_dt * 19.0))
	_zoom_punch = lerpf(_zoom_punch, 0.0, minf(1.0, real_dt * 15.0))

	var sq := _trauma * _trauma
	var t := float(now % 20000000) / 1000000.0
	var sx := (sin(t * 92.0) * 0.65 + _rng.randf_range(-0.35, 0.35)) * max_shake_offset.x * sq
	var sy := (sin(t * 127.0) * 0.65 + _rng.randf_range(-0.35, 0.35)) * max_shake_offset.y * sq
	camera.offset = _rest_offset + Vector2(sx, sy) + _kick

	if _base_zoom_captured:
		camera.zoom = _base_zoom * (1.0 + _zoom_punch)

	if _trauma <= 0.0 and _kick.length_squared() < 0.04 and _zoom_punch <= 0.001:
		reset_camera()
