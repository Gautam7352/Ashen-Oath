extends StaticBody3D

## Breakable cracked dungeon wall hiding secret alcoves (3 hits or heavy spin!).

signal wall_shattered(wall_id: String, pos: Vector3)

const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const MODEL_PATH := "res://assets/models/kaykit/dungeon/wall_cracked.gltf.glb"

@export var wall_id: String = ""
@export var hits_remaining: int = 3

var is_broken: bool = false
var _mesh_node: Node3D


func setup(wid: String, yaw_deg: float = 0.0) -> void:
	wall_id = wid
	rotation_degrees.y = yaw_deg
	add_to_group("breakables")
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.8, 3.2, 0.9)
	col.shape = bs
	col.position = Vector3(0, 1.6, 0)
	add_child(col)

	if ResourceLoader.exists(MODEL_PATH):
		_mesh_node = load(MODEL_PATH).instantiate()
		add_child(_mesh_node)
	# Subtle warm seam glow hinting there's a secret behind it!
	var seam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 2.2, 0.96)
	seam.mesh = bm
	seam.position = Vector3(0, 1.4, 0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 0.80, 0.30, 0.55)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.72, 0.20)
	sm.emission_energy_multiplier = 2.0
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	seam.material_override = sm
	add_child(seam)


func shatter_instant() -> void:
	is_broken = true
	visible = false
	queue_free()


func smash() -> void:
	if is_broken:
		return
	hits_remaining -= 1
	SlashVFXScript.spawn_burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.55, 0.52, 0.58), 6, 3.5)
	if hits_remaining <= 0:
		is_broken = true
		SlashVFXScript.spawn_burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.62, 0.58, 0.65), 16, 5.5)
		wall_shattered.emit(wall_id, global_position)
		queue_free()
