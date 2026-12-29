extends Area3D

## Toxic emerald swamp pool pulsing periodic poison damage to players & enemies!

@export var tick_damage: int = 8
@export var tick_interval: float = 0.85
@export var radius: float = 3.2

var _tick: float = 0.0


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 0.8
	cs.shape = cyl
	cs.position = Vector3(0, 0.3, 0)
	add_child(cs)

	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.06
	cm.radial_segments = 24
	disc.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.14, 0.56, 0.24, 0.72)
	mat.emission_enabled = true
	mat.emission = Color(0.10, 0.44, 0.18)
	mat.emission_energy_multiplier = 0.72
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = mat
	disc.position = Vector3(0, 0.04, 0)
	add_child(disc)


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var bodies := get_overlapping_bodies()
	if bodies.is_empty():
		return
	_tick = tick_interval
	for b in bodies:
		if b.name == "Player" and b.has_method("take_damage"):
			b.take_damage(tick_damage, "Blighted Mire")
		elif b.is_in_group("enemies") and not b.is_dead and b.zone_id != "bell_tower":
			b.apply_damage(tick_damage + 4, 4.0, global_position, false)
