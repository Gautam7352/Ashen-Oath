extends Area3D

## Interactive treasure chest using KayKit chest_gold.glb / chest.glb with golden glow
## pillar and burst reward on open!

signal chest_opened(chest_id: String, pos: Vector3, is_gold: bool)

@export var chest_id: String = ""
@export var is_gold: bool = false
var opened: bool = false
var prompt_text: String = "[E] Open Chest"
var interact_type: String = "chest"
var _beacon: MeshInstance3D


func setup(cid: String, gold_tier: bool, yaw_deg: float = 0.0) -> void:
	chest_id = cid
	is_gold = gold_tier
	rotation_degrees.y = yaw_deg
	prompt_text = "[E] Open Golden Chest" if gold_tier else "[E] Open Chest"
	add_to_group("interactables")

	var path := "res://assets/models/kaykit/dungeon/chest_gold.glb" if gold_tier else "res://assets/models/kaykit/dungeon/chest.glb"
	if ResourceLoader.exists(path):
		var inst: Node3D = load(path).instantiate()
		inst.scale = Vector3(1.15, 1.15, 1.15)
		add_child(inst)

	_beacon = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.08
	cm.bottom_radius = 0.42
	cm.height = 2.8
	_beacon.mesh = cm
	var bm := StandardMaterial3D.new()
	var col := Color(1.0, 0.84, 0.24, 0.14) if gold_tier else Color(0.72, 0.72, 0.98, 0.12)
	bm.albedo_color = col
	bm.emission_enabled = true
	bm.emission = Color(col.r, col.g, col.b)
	bm.emission_energy_multiplier = 0.85
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beacon.material_override = bm
	_beacon.position = Vector3(0, 1.5, 0)
	add_child(_beacon)


func can_interact() -> bool:
	return not opened


func set_opened_silent() -> void:
	opened = true
	if _beacon: _beacon.visible = false


func trigger() -> void:
	if opened:
		return
	opened = true
	if _beacon: _beacon.visible = false
	chest_opened.emit(chest_id, global_position, is_gold)
