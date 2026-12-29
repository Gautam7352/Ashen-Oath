extends Node3D

## Physical 3D spinning loot orb / rarity beam pillar that pops out of slain
## enemies, bosses, chests, and crates and magnetizes into the player.

signal collected(payload: Dictionary)

var payload: Dictionary = {} # {"kind": "gold"|"heal"|"item", ...}
var _player: Node3D = null
var _mesh: MeshInstance3D
var _time: float = 0.0
var _age: float = 0.0
var _base_y: float = 0.45


func setup(p_data: Dictionary, player_ref: Node3D, beam_color: Color, show_pillar: bool = false) -> void:
	payload = p_data
	_player = player_ref

	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.20 if not show_pillar else 0.28
	sm.height = 0.40 if not show_pillar else 0.56
	_mesh.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = beam_color
	mat.emission_enabled = true
	mat.emission = beam_color
	mat.emission_energy_multiplier = 2.8
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh.material_override = mat
	_mesh.position = Vector3(0, _base_y, 0)
	add_child(_mesh)

	if show_pillar:
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.22
		cm.height = 4.2
		beam.mesh = cm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(beam_color.r, beam_color.g, beam_color.b, 0.34)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam.material_override = bmat
		beam.position = Vector3(0, 2.1, 0)
		add_child(beam)


func _process(delta: float) -> void:
	_time += delta
	_age += delta
	if _mesh:
		_mesh.position.y = _base_y + sin(_time * 4.2) * 0.14
		_mesh.rotation.y += delta * 2.5

	if _age < 0.32 or _player == null or not is_instance_valid(_player):
		return
	var d := global_position.distance_to(_player.global_position)
	if d < 5.5:
		var target := _player.global_position + Vector3(0, 0.8, 0)
		global_position = global_position.move_toward(target, (11.5 if d < 2.5 else 6.5) * delta)
	if d < 1.1:
		collected.emit(payload)
		queue_free()
