extends CharacterBody3D

## Temporary allied Skeletal Thrall raised by the Gravekeeper skill "Raise Thrall".

const MODEL_PATH := "res://assets/models/kaykit/skeletons/Skeleton_Minion.glb"

var lifetime: float = 14.0
var damage: int = 18
var _cd: float = 0.0
var _player: Node3D = null
var _anim: AnimationPlayer = null
var _attack_anim_timer: float = 0.0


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
		_anim = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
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


func _get_scaled_damage() -> int:
	var base: float = float(damage)
	if _player != null and is_instance_valid(_player):
		var lvl_val = _player.get("level")
		var lvl: int = int(lvl_val) if lvl_val != null else 1
		var stat_bonus: float = 0.0
		var st = _player.get("stats")
		if st != null and st.has_method("get_stat"):
			stat_bonus = maxf(float(st.get_stat("focus")), float(st.get_stat("might")))
		base = maxf(base, 12.0 + float(lvl - 1) * 3.8 + stat_bonus * 0.4)
	return int(round(base))


func _play_loop(clip: String) -> void:
	if _anim == null or not _anim.has_animation(clip):
		return
	if _anim.current_animation != clip or not _anim.is_playing():
		_anim.play(clip)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	_cd = maxf(0.0, _cd - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)

	if _player != null and is_instance_valid(_player) and _player.get("input_blocked") == true:
		velocity = Vector3.ZERO
		_play_loop("Idle")
		return

	var target: Node3D = null
	var best_d: float = 12.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node3D) or not is_instance_valid(e):
			continue
		if e.get("is_dead") == true or not e.is_visible_in_tree():
			continue
		var enemy_node: Node3D = e as Node3D
		var d: float = global_position.distance_to(enemy_node.global_position)
		if d < best_d:
			best_d = d
			target = enemy_node

	if target != null:
		var dir: Vector3 = target.global_position - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			rotation.y = atan2(dir.x, dir.z)
		if best_d > 2.0:
			velocity = dir.normalized() * 6.5 if dir.length_squared() > 0.01 else Vector3.ZERO
			if _attack_anim_timer <= 0.0:
				_play_loop("Running_A")
		else:
			velocity = Vector3.ZERO
			if _cd <= 0.0:
				_cd = 1.1
				_attack_anim_timer = 0.45
				if _anim and _anim.has_animation("1H_Melee_Attack_Chop"):
					_anim.play("1H_Melee_Attack_Chop")
				if target.has_method("apply_damage"):
					target.apply_damage(_get_scaled_damage(), 12.0, global_position, false)
			elif _attack_anim_timer <= 0.0:
				_play_loop("Idle")
	elif _player != null and is_instance_valid(_player) and global_position.distance_to(_player.global_position) > 3.0:
		var dir: Vector3 = _player.global_position - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			rotation.y = atan2(dir.x, dir.z)
			velocity = dir.normalized() * 6.2
		else:
			velocity = Vector3.ZERO
		_play_loop("Running_A")
	else:
		velocity = Vector3.ZERO
		if _attack_anim_timer <= 0.0:
			_play_loop("Idle")

	move_and_slide()
