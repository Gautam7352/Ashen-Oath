extends Area3D

## Fast 3D projectile used by Skeleton Archers, Cultist Mages, Boss volleys,
## and ranged player spells (with optional soft-homing and high-contrast visuals).

const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")

var direction: Vector3 = Vector3.FORWARD
var speed: float = 14.0
var damage: int = 12
var from_enemy: bool = true
var attacker_name: String = "Skeleton Archer"
var color: Color = Color(1.0, 0.42, 0.22)
var life: float = 2.6
var stagger: float = 15.0
var hit_radius: float = 1.15
var homing_rad_per_sec: float = 0.0

var _target: Node3D = null


func setup(
	dir: Vector3,
	spd: float,
	dmg: int,
	enemy_shot: bool,
	src_name: String,
	col: Color,
	target_node: Node3D = null,
	stagger_dmg: float = 15.0,
	homing_deg_per_sec: float = 0.0
) -> void:
	var flat_dir: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.0001:
		flat_dir = Vector3.FORWARD
	direction = flat_dir.normalized()
	speed = maxf(1.0, spd)
	damage = maxi(1, dmg)
	from_enemy = enemy_shot
	attacker_name = src_name
	color = col
	_target = target_node
	stagger = maxf(0.0, stagger_dmg)
	homing_rad_per_sec = deg_to_rad(maxf(0.0, homing_deg_per_sec))
	hit_radius = 1.15 if from_enemy else 1.35
	rotation.y = atan2(direction.x, direction.z)
	_build_visual()


func _build_visual() -> void:
	# Bright glowing core for instant figure-ground readability
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.20 if from_enemy else 0.22
	sm.height = sm.radius * 2.0
	core.mesh = sm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = color.lerp(Color.WHITE, 0.45)
	cmat.emission_enabled = true
	cmat.emission = color
	cmat.emission_energy_multiplier = 3.6
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = cmat
	add_child(core)

	# Outer translucent halo shell so fast projectiles pop over dark stone floors
	var halo := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.34 if from_enemy else 0.36
	hm.height = hm.radius * 2.0
	halo.mesh = hm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(color.r, color.g, color.b, 0.34)
	hmat.emission_enabled = true
	hmat.emission = color
	hmat.emission_energy_multiplier = 1.6
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override = hmat
	add_child(halo)

	# Tapered motion tail aligned behind the projectile
	var tail := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.02
	tm.bottom_radius = 0.16
	tm.height = 0.95
	tm.radial_segments = 8
	tail.mesh = tm
	tail.rotation.x = -PI * 0.5
	tail.position = Vector3(0.0, 0.0, -0.52)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(color.r, color.g, color.b, 0.46)
	tmat.emission_enabled = true
	tmat.emission = color
	tmat.emission_energy_multiplier = 2.0
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail.material_override = tmat
	add_child(tail)


func _resolve_player() -> Node3D:
	if _target != null and is_instance_valid(_target):
		return _target
	var grouped: Node = get_tree().get_first_node_in_group("player")
	if grouped is Node3D:
		_target = grouped as Node3D
		return _target
	var parent_node: Node = get_parent()
	if parent_node != null:
		var sibling: Node = parent_node.get_node_or_null("Player")
		if sibling is Node3D:
			_target = sibling as Node3D
			return _target
	var scene_root: Node = get_tree().current_scene
	if scene_root != null:
		var rooted: Node = scene_root.get_node_or_null("Player")
		if rooted is Node3D:
			_target = rooted as Node3D
			return _target
	return null


func _apply_homing(delta: float) -> void:
	if homing_rad_per_sec <= 0.0 or _target == null or not is_instance_valid(_target):
		return
	if _target.get("is_dead") == true or not _target.is_visible_in_tree():
		return
	var to_t: Vector3 = _target.global_position - global_position
	to_t.y = 0.0
	if to_t.length_squared() < 0.04:
		return
	var cur_ang: float = atan2(direction.x, direction.z)
	var tgt_ang: float = atan2(to_t.x, to_t.z)
	var diff: float = wrapf(tgt_ang - cur_ang, -PI, PI)
	var max_step: float = homing_rad_per_sec * delta
	var next_ang: float = cur_ang + clampf(diff, -max_step, max_step)
	direction = Vector3(sin(next_ang), 0.0, cos(next_ang))
	rotation.y = next_ang


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return

	_apply_homing(delta)
	global_position += direction * speed * delta

	var fx_parent: Node = get_parent()
	if from_enemy:
		var player: Node3D = _resolve_player()
		if player == null or player.get("is_dead") == true or player.get("input_blocked") == true:
			return
		var dx: float = global_position.x - player.global_position.x
		var dz: float = global_position.z - player.global_position.z
		if (dx * dx + dz * dz) <= hit_radius * hit_radius:
			if player.has_method("take_damage"):
				player.take_damage(damage, attacker_name)
			if fx_parent != null:
				SlashVFXScript.spawn_burst(fx_parent, global_position, color, 6, 2.8)
			queue_free()
	else:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not (e is Node3D) or not is_instance_valid(e):
				continue
			if e.get("is_dead") == true or not e.is_visible_in_tree():
				continue
			var enemy_node: Node3D = e as Node3D
			var ex: float = global_position.x - enemy_node.global_position.x
			var ez: float = global_position.z - enemy_node.global_position.z
			if (ex * ex + ez * ez) <= hit_radius * hit_radius:
				if enemy_node.has_method("apply_damage"):
					enemy_node.apply_damage(damage, stagger, global_position, false)
				if fx_parent != null:
					SlashVFXScript.spawn_burst(fx_parent, global_position, color, 6, 2.8)
				queue_free()
				return
