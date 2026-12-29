extends Area3D

## Fast 3D projectile used by Skeleton Archers, Cultist Mages, and ranged player spells.

const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")

var direction: Vector3 = Vector3.FORWARD
var speed: float = 14.0
var damage: int = 12
var from_enemy: bool = true
var attacker_name: String = "Skeleton Archer"
var color: Color = Color(1.0, 0.42, 0.22)
var life: float = 2.6


func setup(dir: Vector3, spd: float, dmg: int, enemy_shot: bool, src_name: String, col: Color) -> void:
	direction = dir.normalized()
	direction.y = 0.0
	speed = spd
	damage = dmg
	from_enemy = enemy_shot
	attacker_name = src_name
	color = col
	rotation.y = atan2(direction.x, direction.z)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	add_child(mi)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta

	if from_enemy:
		var player := get_parent().get_node_or_null("Player")
		if player and not player.is_dead and global_position.distance_to(player.global_position) < 1.15:
			player.take_damage(damage, attacker_name)
			SlashVFXScript.spawn_burst(get_parent(), global_position, color, 5, 2.5)
			queue_free()
	else:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_dead and global_position.distance_to(e.global_position) < 1.25:
				e.apply_damage(damage, 15.0, global_position, false)
				SlashVFXScript.spawn_burst(get_parent(), global_position, color, 5, 2.5)
				queue_free()
				return
