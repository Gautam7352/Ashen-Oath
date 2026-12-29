extends Label3D

## Short-lived rising 3D floating combat number / status text.

var _velocity: Vector3 = Vector3(0, 2.2, 0)
var _life: float = 0.75
var _max_life: float = 0.75


func setup(text_val: String, color_val: Color, is_big: bool = false) -> void:
	text = text_val
	modulate = color_val
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	font_size = 44 if is_big else 30
	outline_size = 6
	outline_modulate = Color(0.04, 0.03, 0.06, 0.9)
	_velocity = Vector3(randf_range(-0.6, 0.6), 2.6 if is_big else 2.0, randf_range(-0.6, 0.6))


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	global_position += _velocity * delta
	_velocity.y *= 0.94
	modulate.a = clampf(_life / _max_life, 0.0, 1.0)
