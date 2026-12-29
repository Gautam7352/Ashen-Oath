extends Area3D

## Stylized 3D projectile used by Skeleton Archers, Cultist Mages, and Crossbow/Wand/Staff attacks.
## Uses CC0 KayKit arrow.gltf for arrows/bolts and an elongated glowing crystal bolt for magic.

const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const ARROW_MODEL := "res://assets/models/kaykit/weapons/arrow.gltf"

var direction: Vector3 = Vector3.FORWARD
var speed: float = 14.0
var damage: int = 12
var stagger_dmg: float = 15.0
var from_enemy: bool = true
var attacker_name: String = "Skeleton Archer"
var color: Color = Color(1.0, 0.42, 0.22)
var life: float = 2.6
var _on_hit_cb: Callable = Callable()


func setup(
	dir: Vector3,
	spd: float,
	dmg: int,
	enemy_shot: bool,
	src_name: String,
	col: Color,
	proj_kind: String = "magic",
	stagger: float = 15.0,
	on_hit_cb: Callable = Callable()
) -> void:
	direction = Vector3(dir.x, 0.0, dir.z)
	if direction.length_squared() < 0.0001:
		direction = Vector3.FORWARD
	else:
		direction = direction.normalized()
	speed = spd
	damage = dmg
	stagger_dmg = stagger
	from_enemy = enemy_shot
	attacker_name = src_name
	color = col
	_on_hit_cb = on_hit_cb
	rotation.y = atan2(direction.x, direction.z)

	if proj_kind == "arrow" and ResourceLoader.exists(ARROW_MODEL):
		var arrow: Node3D = load(ARROW_MODEL).instantiate()
		arrow.scale = Vector3(1.25, 1.25, 1.25)
		arrow.rotation_degrees.y = 180.0
		add_child(arrow)
	else:
		# Elongated glowing shard bolt (replaces flat SphereMesh)
		var core := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.24, 0.62, 0.24)
		core.mesh = pm
		core.rotation_degrees.x = 90.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col.lightened(0.22)
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 3.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		core.material_override = mat
		add_child(core)

		var tail := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.02
		tm.bottom_radius = 0.14
		tm.height = 0.95
		tail.mesh = tm
		tail.position = Vector3(0, 0, -0.55)
		tail.rotation_degrees.x = 90.0
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = Color(col.r, col.g, col.b, 0.42)
		tmat.emission_enabled = true
		tmat.emission = col
		tmat.emission_energy_multiplier = 1.8
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tail.material_override = tmat
		add_child(tail)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta

	if from_enemy:
		var player := get_tree().get_first_node_in_group("player")
		if player == null and get_parent():
			player = get_parent().get_node_or_null("Player")
		if player and not player.is_dead and global_position.distance_to(player.global_position) < 1.15:
			player.take_damage(damage, attacker_name)
			SlashVFXScript.spawn_burst(get_parent(), global_position, color, 5, 2.5)
			queue_free()
	else:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_dead and e.is_visible_in_tree() and global_position.distance_to(e.global_position) < 1.35:
				if _on_hit_cb.is_valid():
					_on_hit_cb.call(e)
				else:
					e.apply_damage(damage, stagger_dmg, global_position, false)
				SlashVFXScript.spawn_burst(get_parent(), global_position, color, 6, 2.8)
				queue_free()
				return
