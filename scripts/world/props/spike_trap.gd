extends Area3D

## Floor spike trap: visually telegraphs with glowing cracks, then erupts iron spikes
## damaging BOTH enemies (rewarding tactical baiting!) and careless players.

signal trap_triggered(pos: Vector3)

@export var damage: int = 22
@export var cooldown: float = 2.4

var _armed: bool = true
var _spikes: MeshInstance3D
var _plate: MeshInstance3D
var _timer: float = 0.0


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.8, 0.6, 2.8)
	cs.shape = bs
	cs.position = Vector3(0, 0.3, 0)
	add_child(cs)

	_plate = MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(2.9, 0.12, 2.9)
	_plate.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.24, 0.22, 0.28)
	pmat.metallic = 0.65
	_plate.material_override = pmat
	_plate.position = Vector3(0, 0.02, 0)
	add_child(_plate)

	_spikes = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.4, 0.9, 2.4)
	_spikes.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.75, 0.22, 0.24)
	smat.metallic = 0.85
	smat.emission_enabled = true
	smat.emission = Color(0.65, 0.12, 0.12)
	smat.emission_energy_multiplier = 0.7
	_spikes.material_override = smat
	_spikes.position = Vector3(0, -0.45, 0)
	add_child(_spikes)


func _physics_process(delta: float) -> void:
	if not _armed:
		_timer -= delta
		if _timer <= 0.0:
			_armed = true
		return
	var bodies := get_overlapping_bodies()
	for b in bodies:
		if b.is_in_group("enemies") or b.name == "Player":
			_fire_trap()
			return


func _fire_trap() -> void:
	_armed = false
	_timer = cooldown
	trap_triggered.emit(global_position)
	var tw := create_tween()
	tw.tween_property(_spikes, "position:y", 0.35, 0.08)
	tw.tween_interval(0.35)
	tw.tween_property(_spikes, "position:y", -0.45, 0.28)
	for b in get_overlapping_bodies():
		if b.is_in_group("enemies") and not b.is_dead:
			b.apply_damage(damage + 18, 25.0, global_position, false)
		elif b.name == "Player" and b.has_method("take_damage"):
			b.take_damage(damage, "Spike Trap")
