extends Area3D

## Path of Fire rhythmic lava floor tile (Shadowborn Chapter 5 signature gauntlet!).

@export var cycle_period: float = 3.2
@export var phase_offset: float = 0.0
@export var damage: int = 16

var _t: float = 0.0
var _mat: StandardMaterial3D
var _active: bool = false
var _dmg_cd: float = 0.0


func _ready() -> void:
	_t = phase_offset
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.4, 0.6, 3.4)
	cs.shape = bs
	cs.position = Vector3(0, 0.3, 0)
	add_child(cs)

	var tile := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.5, 0.14, 3.5)
	tile.mesh = bm
	tile.position = Vector3(0, 0.03, 0)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.32, 0.18, 0.16)
	tile.material_override = _mat
	add_child(tile)


func _physics_process(delta: float) -> void:
	_t = fmod(_t + delta, cycle_period)
	_dmg_cd = maxf(0.0, _dmg_cd - delta)
	var ratio := _t / cycle_period
	_active = ratio > 0.62
	var warning := ratio > 0.42 and not _active
	if _mat:
		if _active:
			_mat.albedo_color = Color(1.0, 0.32, 0.10)
			_mat.emission_enabled = true
			_mat.emission = Color(1.0, 0.28, 0.08)
			_mat.emission_energy_multiplier = 2.4
		elif warning:
			_mat.albedo_color = Color(0.85, 0.45, 0.12)
			_mat.emission_enabled = true
			_mat.emission = Color(0.85, 0.35, 0.08)
			_mat.emission_energy_multiplier = 0.7
		else:
			_mat.albedo_color = Color(0.24, 0.16, 0.18)
			_mat.emission_enabled = false

	if _active and _dmg_cd <= 0.0:
		for b in get_overlapping_bodies():
			if b.name == "Player" and b.has_method("take_damage"):
				b.take_damage(damage, "Path of Fire")
				_dmg_cd = 0.65
			elif b.is_in_group("enemies") and not b.is_dead:
				b.apply_damage(damage + 8, 5.0, global_position, false)
				_dmg_cd = 0.65
