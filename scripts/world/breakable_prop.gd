extends StaticBody3D

## Breakable KayKit barrels & crates that shatter into splinters when struck.

signal smashed(pos: Vector3, is_urn: bool)

const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")

@export var is_urn: bool = false
var is_broken: bool = false


func _ready() -> void:
	add_to_group("breakables")
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.95, 1.05, 0.95)
	col.shape = bs
	col.position = Vector3(0, 0.5, 0)
	add_child(col)

	var path := "res://assets/models/kaykit/dungeon/barrel_large.gltf.glb" if is_urn else "res://assets/models/kaykit/dungeon/crates_stacked.gltf.glb"
	if ResourceLoader.exists(path):
		var inst: Node3D = load(path).instantiate()
		inst.scale = Vector3(0.82, 0.82, 0.82) if not is_urn else Vector3(0.92, 0.92, 0.92)
		add_child(inst)


func smash() -> void:
	if is_broken:
		return
	is_broken = true
	SlashVFXScript.spawn_burst(get_parent(), global_position, Color(0.58, 0.36, 0.18), 10, 4.0)
	smashed.emit(global_position, is_urn)
	queue_free()
