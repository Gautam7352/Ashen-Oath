class_name SlashVFX
extends Node3D

## Crisp melee crescent slash arc, impact sparks, bone shatter, and loot light beam helpers.
## Reuses shared meshes and bounded material caches (animated via GeometryInstance3D.transparency)
## to eliminate per-hit mesh/material allocations and GC churn.

const _MAX_MAT_CACHE: int = 32
const _MAX_TORUS_CACHE: int = 24

static var _shared_box_mesh: BoxMesh = null
static var _arc_mat_cache: Dictionary = {}
static var _burst_mat_cache: Dictionary = {}
static var _torus_mesh_cache: Dictionary = {}


static func clear_caches() -> void:
	_shared_box_mesh = null
	_arc_mat_cache.clear()
	_burst_mat_cache.clear()
	_torus_mesh_cache.clear()


static func _color_key(color: Color) -> int:
	var r: int = clampi(int(round(color.r * 31.0)), 0, 31)
	var g: int = clampi(int(round(color.g * 31.0)), 0, 31)
	var b: int = clampi(int(round(color.b * 31.0)), 0, 31)
	return (r << 10) | (g << 5) | b


static func _get_box_mesh() -> BoxMesh:
	if _shared_box_mesh == null:
		_shared_box_mesh = BoxMesh.new()
		_shared_box_mesh.size = Vector3.ONE
	return _shared_box_mesh


static func _get_torus_mesh(radius: float, wide: bool) -> TorusMesh:
	var q_rad: int = maxi(1, int(round(radius * 10.0)))
	var key: int = (q_rad << 1) | (1 if wide else 0)
	if _torus_mesh_cache.has(key):
		return _torus_mesh_cache[key] as TorusMesh
	var r: float = float(q_rad) / 10.0
	var torus := TorusMesh.new()
	torus.inner_radius = r * (0.80 if wide else 0.72)
	torus.outer_radius = r
	torus.rings = 28
	torus.ring_segments = 10
	if _torus_mesh_cache.size() >= _MAX_TORUS_CACHE:
		_torus_mesh_cache.clear()
	_torus_mesh_cache[key] = torus
	return torus


static func _get_arc_material(color: Color) -> StandardMaterial3D:
	var key: int = _color_key(color)
	if _arc_mat_cache.has(key):
		return _arc_mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.38)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.25
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _arc_mat_cache.size() >= _MAX_MAT_CACHE:
		_arc_mat_cache.clear()
	_arc_mat_cache[key] = mat
	return mat


static func _get_burst_material(color: Color) -> StandardMaterial3D:
	var key: int = _color_key(color)
	if _burst_mat_cache.has(key):
		return _burst_mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 1.0)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _burst_mat_cache.size() >= _MAX_MAT_CACHE:
		_burst_mat_cache.clear()
	_burst_mat_cache[key] = mat
	return mat


static func spawn_slash_arc(parent: Node, origin: Vector3, yaw: float, color: Color, radius: float = 2.6, wide: bool = false) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var pivot := Node3D.new()
	pivot.position = origin + Vector3(0, 1.05, 0)
	pivot.rotation.y = yaw
	parent.add_child(pivot)

	var arc := MeshInstance3D.new()
	arc.mesh = _get_torus_mesh(radius, wide)
	arc.material_override = _get_arc_material(color)
	arc.scale = Vector3(1.0, 0.08 if not wide else 0.12, 1.0)
	arc.transparency = 0.15
	pivot.add_child(arc)

	var tw := pivot.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(1.22, 0.03, 1.22), 0.20)
	tw.tween_property(arc, "transparency", 1.0, 0.20)
	tw.chain().tween_callback(pivot.queue_free)


static func spawn_burst(parent: Node, origin: Vector3, color: Color, count: int = 10, spread: float = 4.2) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var box_mesh := _get_box_mesh()
	var mat := _get_burst_material(color)
	for i in range(count):
		var p := MeshInstance3D.new()
		var sz := randf_range(0.08, 0.20)
		p.mesh = box_mesh
		p.material_override = mat
		p.scale = Vector3(sz, sz, sz)
		p.transparency = 0.0
		p.position = origin + Vector3(0, 0.7, 0)
		parent.add_child(p)

		var vel := Vector3(randf_range(-spread, spread), randf_range(1.8, 5.2), randf_range(-spread, spread))
		var dest := p.position + vel * 0.35 + Vector3(0, -0.5, 0)
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", dest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", Vector3(randf() * 6.0, randf() * 6.0, randf() * 6.0), 0.42)
		tw.tween_property(p, "transparency", 1.0, 0.42)
		tw.chain().tween_callback(p.queue_free)

