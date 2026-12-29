extends CharacterBody3D

## Temporary allied Skeletal Thrall raised by the Gravekeeper skill "Raise Thrall".

const MODEL_PATH := "res://assets/models/kaykit/skeletons/Skeleton_Minion.glb"

var lifetime: float = 14.0
var damage: int = 18
var _cd: float = 0.0
var _player: Node3D = null
var _anim: AnimationPlayer


func setup(player_ref: Node3D) -> void:
	_player = player_ref
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.4
	cs.height = 1.0
	col.shape = cs
	add_child(col)
	if ResourceLoader.exists(MODEL_PATH):
		var m: Node3D = load(MODEL_PATH).instantiate()
		m.position = Vector3(0, -1.0, 0)
		m.scale = Vector3(0.95, 0.95, 0.95)
		add_child(m)
		_tint_ally(m)
		_anim = m.find_child("AnimationPlayer", true, false)
		if _anim and _anim.has_animation("Idle"):
			_anim.play("Idle")


func _tint_ally(n: Node) -> void:
	if n is MeshInstance3D:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.32, 0.95, 0.58, 0.85)
		mat.emission_enabled = true
		mat.emission = Color(0.22, 0.78, 0.44)
		mat.emission_energy_multiplier = 0.55
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		n.material_override = mat
	for c in n.get_children():
		_tint_ally(c)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	_cd = maxf(0.0, _cd - delta)
	var target: Node3D = null
	var best_d := 12.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead: continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			target = e
	if target:
		var dir := target.global_position - global_position
		dir.y = 0.0
		rotation.y = atan2(dir.x, dir.z)
		if best_d > 2.0:
			velocity = dir.normalized() * 6.5
			if _anim and _anim.has_animation("Running_A"): _anim.play("Running_A")
		else:
			velocity = Vector3.ZERO
			if _cd <= 0.0:
				_cd = 1.1
				if _anim and _anim.has_animation("1H_Melee_Attack_Chop"): _anim.play("1H_Melee_Attack_Chop")
				target.apply_damage(damage, 12.0, global_position, false)
	elif _player and global_position.distance_to(_player.global_position) > 3.0:
		var dir := _player.global_position - global_position
		dir.y = 0.0
		velocity = dir.normalized() * 6.2
	else:
		velocity = Vector3.ZERO
	move_and_slide()
