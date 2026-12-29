extends StaticBody3D

## Explosive oil cask: strike once (or catch in chain blast) to ignite a bright fuse flash
## and detonate in a fiery AoE blast that damages and staggers nearby enemies!

signal exploded(pos: Vector3, radius: float, damage: int)

const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const MODEL_PATH := "res://assets/models/kaykit/dungeon/keg_decorated.gltf.glb"

@export var blast_radius: float = 5.0
@export var blast_damage: int = 75

var _armed: bool = false
var is_broken: bool = false
var _model: Node3D


func _ready() -> void:
	add_to_group("breakables")
	add_to_group("explosive_casks")
	var col := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.55
	cs.height = 1.15
	col.shape = cs
	col.position = Vector3(0, 0.55, 0)
	add_child(col)

	if ResourceLoader.exists(MODEL_PATH):
		_model = load(MODEL_PATH).instantiate()
		_model.scale = Vector3(1.05, 1.05, 1.05)
		add_child(_model)
	# Subtle glowing red-orange band so players immediately recognize interactive casks!
	var band := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.50
	band.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.35, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.32, 0.08)
	mat.emission_energy_multiplier = 2.4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	band.material_override = mat
	band.position = Vector3(0, 0.65, 0)
	add_child(band)


func smash() -> void:
	if _armed or is_broken:
		return
	_armed = true
	var tw := create_tween()
	if _model:
		tw.tween_property(_model, "scale", Vector3(1.22, 1.18, 1.22), 0.18)
	else:
		tw.tween_interval(0.18)
	tw.tween_callback(_detonate)


func _detonate() -> void:
	if is_broken:
		return
	is_broken = true
	SlashVFXScript.spawn_slash_arc(get_parent(), global_position, 0.0, Color(1.0, 0.42, 0.10), blast_radius, true)
	SlashVFXScript.spawn_burst(get_parent(), global_position, Color(1.0, 0.58, 0.16), 18, 6.0)
	exploded.emit(global_position, blast_radius, blast_damage)
	queue_free()
