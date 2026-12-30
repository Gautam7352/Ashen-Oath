extends Camera3D

## Configurable isometric ARPG camera supporting:
## - Perspective <-> Orthographic projection toggle
## - Scroll-wheel / two-finger pinch zoom (toggleable fixed)
## - Wall / pillar occlusion fade ("off" | "cutaway" | "fade")
## - Screen-shake trauma toggle & dynamic takedown/boss framing.

@export var target_path: NodePath
@export var offset: Vector3 = Vector3(7.6, 8.8, 7.6)
@export var follow_speed: float = 8.0
@export var shake_enabled: bool = true
@export var shake_scale: float = 1.0

var orbit_title: bool = true
var zoom_enabled: bool = true
var zoom_distance: float = 1.0 # 0.65..1.55
var occlusion_mode: String = "fade" # "off" | "cutaway" | "fade"
var _orbit_angle: float = 0.45
var _target: Node3D = null
var _trauma: float = 0.0
var _zoom_punch: float = 0.0
var _faded_nodes: Dictionary = {} # instance_id -> Node3D
var _pinch_touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path)
	if _target:
		global_position = _target.global_position + offset
		look_at(_target.global_position + Vector3(0, 1.0, 0), Vector3.UP)


func _exit_tree() -> void:
	_restore_all_faded()
	_target = null


func apply_settings(projection_mode: String, allow_zoom: bool, zoom_val: float, occ_mode: String, allow_shake: bool) -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL if projection_mode == "orthographic" else Camera3D.PROJECTION_PERSPECTIVE
	zoom_enabled = allow_zoom
	zoom_distance = clampf(zoom_val, 0.65, 1.55) if allow_zoom else 1.0
	occlusion_mode = occ_mode if occ_mode in ["off", "cutaway", "fade"] else "fade"
	shake_enabled = allow_shake
	if projection == Camera3D.PROJECTION_ORTHOGONAL:
		size = 12.5 * zoom_distance
	else:
		fov = 48.0
	if occlusion_mode == "off":
		_restore_all_faded()


func add_shake(amount: float) -> void:
	if not shake_enabled or shake_scale <= 0.0:
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func zoom_punch(amount: float = 0.25) -> void:
	if not shake_enabled:
		return
	_zoom_punch = clampf(amount, 0.0, 0.45)


func reset_pinch_touches() -> void:
	_pinch_touches.clear()
	_prev_pinch_dist = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if orbit_title or not zoom_enabled or (get_tree() != null and get_tree().paused):
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_distance = clampf(zoom_distance - 0.08, 0.65, 1.55)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_distance = clampf(zoom_distance + 0.08, 0.65, 1.55)
		if projection == Camera3D.PROJECTION_ORTHOGONAL:
			size = 12.5 * zoom_distance
	elif event is InputEventScreenTouch:
		if event.pressed:
			_pinch_touches[event.index] = event.position
		else:
			_pinch_touches.erase(event.index)
			_prev_pinch_dist = 0.0
	elif event is InputEventScreenDrag and _pinch_touches.has(event.index):
		_pinch_touches[event.index] = event.position
		if _pinch_touches.size() == 2:
			var pts: Array = _pinch_touches.values()
			var d := Vector2(pts[0]).distance_to(Vector2(pts[1]))
			if _prev_pinch_dist > 1.0:
				var diff := (_prev_pinch_dist - d) * 0.0025
				zoom_distance = clampf(zoom_distance + diff, 0.65, 1.55)
				if projection == Camera3D.PROJECTION_ORTHOGONAL:
					size = 12.5 * zoom_distance
			_prev_pinch_dist = d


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
		var scale_z := zoom_distance * (1.0 - _zoom_punch)
		desired = _target.global_position + offset * scale_z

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

	if not orbit_title and occlusion_mode != "off":
		_update_occlusion_fade(look_pt)


func _update_occlusion_fade(target_pt: Vector3) -> void:
	var seen: Dictionary = {}
	var space := get_world_3d().direct_space_state
	if space:
		var query := PhysicsRayQueryParameters3D.create(global_position, target_pt)
		query.exclude = [_target.get_rid()] if _target is CollisionObject3D else []
		for _i in range(4):
			var res := space.intersect_ray(query)
			if res.is_empty():
				break
			var col = res.get("collider")
			if col is Node3D and col.is_in_group("occluder"):
				seen[col.get_instance_id()] = col
				if occlusion_mode == "cutaway":
					col.visible = false
				else:
					for mi in col.find_children("*", "MeshInstance3D", true, false):
						if mi is GeometryInstance3D:
							mi.transparency = 0.72
				query.exclude.append(col.get_rid())
			else:
				break
	for iid in _faded_nodes.keys():
		if not seen.has(iid):
			var old = _faded_nodes[iid]
			if is_instance_valid(old):
				old.visible = true
				for mi in old.find_children("*", "MeshInstance3D", true, false):
					if mi is GeometryInstance3D:
						mi.transparency = 0.0
	_faded_nodes = seen


func _restore_all_faded() -> void:
	for iid in _faded_nodes.keys():
		var old = _faded_nodes[iid]
		if is_instance_valid(old):
			old.visible = true
			for mi in old.find_children("*", "MeshInstance3D", true, false):
				if mi is GeometryInstance3D:
					mi.transparency = 0.0
	_faded_nodes.clear()
