extends Camera3D

## Smooth isometric ARPG camera with Title Screen orbit, screen-shake trauma,
## and dynamic takedown/boss framing.

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(7.6, 8.8, 7.6)
@export var follow_speed: float = 8.0
@export var shake_enabled: bool = true
@export var shake_scale: float = 1.0

var orbit_title: bool = true
var _orbit_angle: float = 0.45
var _target: Node3D = null
var _trauma: float = 0.0
var _zoom_punch: float = 0.0


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path)
	if _target:
		global_position = _target.global_position + offset
		look_at(_target.global_position + Vector3(0, 1.0, 0), Vector3.UP)


func _exit_tree() -> void:
	_target = null


func add_shake(amount: float) -> void:
	if not shake_enabled or shake_scale <= 0.0:
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func zoom_punch(amount: float = 0.25) -> void:
	_zoom_punch = clampf(amount, 0.0, 0.45)


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return

	# Linear ~238ms decay (full 1.0 trauma clears in ~0.24s) so hits feel crisp without hiding telegraphs.
	_trauma = maxf(0.0, _trauma - delta * 4.2)
	_zoom_punch = lerpf(_zoom_punch, 0.0, minf(1.0, delta * 5.0))

	var look_pt := _target.global_position + Vector3(0, 1.0, 0)
	var desired: Vector3
	if orbit_title:
		_orbit_angle += delta * 0.22
		desired = look_pt + Vector3(cos(_orbit_angle) * 5.8, 3.0, sin(_orbit_angle) * 5.8)
	else:
		desired = _target.global_position + offset * (1.0 - _zoom_punch)

	global_position = global_position.lerp(desired, minf(1.0, follow_speed * delta))

	var shake_off := Vector3.ZERO
	if shake_enabled and shake_scale > 0.0 and _trauma > 0.001:
		var shake_mag := _trauma * _trauma * 0.48 * clampf(shake_scale, 0.0, 1.5)
		shake_off = Vector3(
			randf_range(-shake_mag, shake_mag),
			randf_range(-shake_mag * 0.65, shake_mag * 0.65),
			randf_range(-shake_mag, shake_mag)
		)
	look_at(look_pt + shake_off, Vector3.UP)

