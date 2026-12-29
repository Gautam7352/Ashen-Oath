extends StaticBody3D

## Locked iron gate / seal doorway requiring either a Key ID (e.g. "chapel_key", "cage_key")
## or a brazier seal count. Swings/slides open smoothly and persists via QuestManager.

signal gate_opened(gate_id: String)

@export var gate_id: String = ""
@export var required_key: String = ""
@export var required_braziers: int = 0
@export var display_name: String = "Locked Gate"

var is_open: bool = false
var _door_mesh: Node3D
var _col: CollisionShape3D


func setup(gid: String, req_key: String, req_braziers: int, dname: String, mesh_path: String = "") -> void:
	gate_id = gid
	required_key = req_key
	required_braziers = req_braziers
	display_name = dname

	_col = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.6, 3.2, 0.7)
	_col.shape = bs
	_col.position = Vector3(0, 1.6, 0)
	add_child(_col)

	if mesh_path != "" and ResourceLoader.exists(mesh_path):
		_door_mesh = load(mesh_path).instantiate()
		add_child(_door_mesh)
	else:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.6, 3.2, 0.35)
		m.mesh = bm
		m.position = Vector3(0, 1.6, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.28, 0.24, 0.30)
		mat.metallic = 0.7
		mat.roughness = 0.45
		m.material_override = mat
		add_child(m)
		_door_mesh = m


func open_gate(instant: bool = false) -> void:
	if is_open:
		return
	is_open = true
	if _col:
		_col.disabled = true
	if _door_mesh:
		if instant:
			_door_mesh.position.y -= 3.3
			visible = false
		else:
			var tw := create_tween()
			tw.tween_property(_door_mesh, "position:y", _door_mesh.position.y - 3.3, 0.75)
			tw.chain().tween_callback(func() -> void: visible = false)
	gate_opened.emit(gate_id)
