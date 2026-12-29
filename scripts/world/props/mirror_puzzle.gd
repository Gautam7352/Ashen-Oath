extends Area3D

## Shadowborn-signature Looking Glass Mirror Puzzle!
## Rotate each mirror with [E] until its glowing arcane beam aligns cleanly (step == target_step).

signal aligned_changed(mirror_id: String, is_aligned: bool)

@export var mirror_id: String = ""
var current_step: int = 0 # 0..3 (90 deg steps)
var target_step: int = 2
var prompt_text: String = "[E] Rotate Looking Glass"
var interact_type: String = "mirror"
var _beam: MeshInstance3D
var _is_aligned: bool = false


func setup(mid: String, start_step: int, goal_step: int) -> void:
	mirror_id = mid
	current_step = start_step % 4
	target_step = goal_step % 4
	add_to_group("interactables")
	add_to_group("mirrors")

	var frame := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 2.2, 0.25)
	frame.mesh = bm
	frame.position = Vector3(0, 1.1, 0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.55, 0.72, 0.96)
	fmat.metallic = 0.9
	fmat.roughness = 0.15
	frame.material_override = fmat
	add_child(frame)

	_beam = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.10
	cm.bottom_radius = 0.10
	cm.height = 8.0
	_beam.mesh = cm
	_beam.rotation_degrees = Vector3(90, 0, 0)
	_beam.position = Vector3(0, 1.2, 4.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.42, 0.85, 1.0, 0.72)
	bmat.emission_enabled = true
	bmat.emission = Color(0.35, 0.82, 1.0)
	bmat.emission_energy_multiplier = 2.6
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam.material_override = bmat
	add_child(_beam)

	_apply_rot(false)


func can_interact() -> bool:
	return not _is_aligned


func set_aligned_silent() -> void:
	current_step = target_step
	_apply_rot(false)


func trigger() -> void:
	if _is_aligned: return
	current_step = (current_step + 1) % 4
	_apply_rot(true)


func _apply_rot(emit_sig: bool) -> void:
	rotation_degrees.y = float(current_step) * 90.0
	_is_aligned = (current_step == target_step)
	if _beam and _beam.material_override is StandardMaterial3D:
		var m: StandardMaterial3D = _beam.material_override
		var col := Color(0.32, 1.0, 0.56) if _is_aligned else Color(0.38, 0.80, 1.0)
		m.albedo_color = Color(col.r, col.g, col.b, 0.78)
		m.emission = col
	if emit_sig:
		aligned_changed.emit(mirror_id, _is_aligned)
