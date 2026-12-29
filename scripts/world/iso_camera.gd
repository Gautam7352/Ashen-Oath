extends Camera3D

## Smooth isometric ARPG camera with Title Screen orbit, screen-shake trauma,
## and dynamic takedown/boss framing.

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(7.6, 8.8, 7.6)
@export var follow_speed: float = 8.0

var orbit_title: bool = true
var _orbit_angle: float = 0.45
var _target: Node3D
var _trauma: float = 0.0
var _zoom_punch: float = 0.0


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path)
	if _target:
		global_position = _target.global_position + offset
		look_at(_target.global_position + Vector3(0, 1.0, 0), Vector3.UP)


func add_shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func zoom_punch(amount: float = 0.25) -> void:
	_zoom_punch = clampf(amount, 0.0, 0.45)


func _physics_process(delta: float) -> void:
	if not _target:
		return

	_trauma = maxf(0.0, _trauma - delta * 2.4)
	_zoom_punch = lerpf(_zoom_punch, 0.0, minf(1.0, delta * 5.0))

	var look_pt := _target.global_position + Vector3(0, 1.0, 0)
	var desired: Vector3
	if orbit_title:
		_orbit_angle += delta * 0.22
		desired = look_pt + Vector3(cos(_orbit_angle) * 5.8, 3.0, sin(_orbit_angle) * 5.8)
	else:
		desired = _target.global_position + offset * (1.0 - _zoom_punch)

	global_position = global_position.lerp(desired, minf(1.0, follow_speed * delta))

	var shake_mag := _trauma * _trauma * 0.65
	var shake_off := Vector3(randf_range(-shake_mag, shake_mag), randf_range(-shake_mag, shake_mag), randf_range(-shake_mag, shake_mag))
	look_at(look_pt + shake_off, Vector3.UP)
