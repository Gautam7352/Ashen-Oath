class_name InputAdapter
extends RefCounted

## Decoupled cross-platform input adapter (strict Shadowborn: NO lock-on, NO native gamepad).
## Supports:
##   - "pc":         WASD/Arrows iso move, LMB/J tap/hold-charge, Space dodge, Tab swap, Q potion, E interact, 1-4 skills
##   - "arcade":     Left floating virtual joystick, ~30deg soft directional cone on attack press (zero lock!), hold ATK radial charge
##   - "dual_stick": Left stick moves, right stick aims manually & fires continuously past deadzone (zero lock!)
## Includes a Hades-style 120ms input buffer for crisp recovery-canceling.

const BUFFER_WINDOW_SEC: float = 0.12
const ARCADE_CONE_HALF_DEG: float = 30.0
const DUAL_STICK_DEADZONE: float = 0.22

var mode: String = "pc" # "pc" | "arcade" | "dual_stick"
var touch_move: Vector2 = Vector2.ZERO
var touch_aim: Vector2 = Vector2.ZERO
var touch_attack_held: bool = false
var _buffers: Dictionary = {} # action_name -> remaining_sec


func set_mode(new_mode: String) -> void:
	mode = new_mode if new_mode in ["pc", "arcade", "dual_stick"] else "pc"


func buffer_action(action: String, window: float = BUFFER_WINDOW_SEC) -> void:
	_buffers[action] = window


func tick(delta: float) -> void:
	for k in _buffers.keys():
		_buffers[k] = maxf(0.0, float(_buffers[k]) - delta)


func has_buffered(action: String) -> bool:
	return float(_buffers.get(action, 0.0)) > 0.0


func consume_buffered(action: String) -> bool:
	if has_buffered(action):
		_buffers[action] = 0.0
		return true
	return false


func get_iso_move_dir() -> Vector3:
	var raw := Vector2.ZERO
	if touch_move.length_squared() > 0.01:
		raw = touch_move
	else:
		raw = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var d := Vector3(raw.x + raw.y, 0.0, raw.y - raw.x)
	if d.length_squared() > 0.001:
		return d.normalized()
	return Vector3.ZERO


func get_dual_stick_aim_dir() -> Vector3:
	if mode != "dual_stick" or touch_aim.length() < DUAL_STICK_DEADZONE:
		return Vector3.ZERO
	var d := Vector3(touch_aim.x + touch_aim.y, 0.0, touch_aim.y - touch_aim.x)
	return d.normalized() if d.length_squared() > 0.001 else Vector3.ZERO


func is_dual_stick_firing() -> bool:
	return mode == "dual_stick" and touch_aim.length() >= DUAL_STICK_DEADZONE


## Pure math helper (unit-testable): finds the closest enemy inside the forward ~30deg soft cone.
## Returns -1 if no candidate is within the cone (NEVER locks behind or outside the cone).
static func pick_arcade_cone_target_index(
	origin: Vector3,
	facing_yaw: float,
	candidates: Array[Vector3],
	max_range: float = 5.5,
	half_cone_deg: float = ARCADE_CONE_HALF_DEG
) -> int:
	var fwd := Vector3(sin(facing_yaw), 0.0, cos(facing_yaw)).normalized()
	var min_dot := cos(deg_to_rad(half_cone_deg))
	var best_idx := -1
	var best_dist := max_range
	for i in range(candidates.size()):
		var to_t := candidates[i] - origin
		to_t.y = 0.0
		var d := to_t.length()
		if d < 0.001 or d > best_dist:
			continue
		if fwd.dot(to_t / d) >= min_dot:
			best_dist = d
			best_idx = i
	return best_idx
