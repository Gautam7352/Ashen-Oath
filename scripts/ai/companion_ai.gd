extends CharacterBody3D

## Ser Tomas — Loyal Hireable Companion Knight (unlocked in Ch.1 Graveyard cage rescue!).
## Follows the player, engages nearby visible enemies, bashes staggered foes, and pops short barks.

signal bark(text: String, pos: Vector3)

const MODEL_PATH := "res://assets/models/kaykit/characters/Knight.glb"
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")

var follow_enabled: bool = true
var attack_damage: int = 20
var attack_cooldown: float = 1.25

var _player: Node3D = null
var _anim: AnimationPlayer = null
var _current_anim: String = ""
var _cd_timer: float = 0.0
var _bark_cd: float = 0.0


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.42
	cs.height = 1.1
	col.shape = cs
	add_child(col)

	if ResourceLoader.exists(MODEL_PATH):
		var inst: Node3D = load(MODEL_PATH).instantiate()
		inst.position = Vector3(0, -1.0, 0)
		inst.scale = Vector3(1.02, 1.02, 1.02)
		add_child(inst)
		preload("res://scripts/visuals/hero_rig.gd").clean_extra_gear(inst, false)
		_anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_play("Idle", true)

	var ally_ring: MeshInstance3D = FXFactoryScript.make_ground_ring(0.68, Color(0.28, 0.90, 0.56, 0.55))
	ally_ring.position.y = -0.96
	add_child(ally_ring)


func set_player_ref(p: Node3D) -> void:
	_player = p


func _get_scaled_damage() -> int:
	var base: float = float(attack_damage)
	if _player != null and is_instance_valid(_player):
		var lvl_val = _player.get("level")
		var lvl: int = int(lvl_val) if lvl_val != null else 1
		var might_val: float = 0.0
		var st = _player.get("stats")
		if st != null and st.has_method("get_stat"):
			might_val = float(st.get_stat("might"))
		base = maxf(base, 14.0 + float(lvl - 1) * 4.5 + might_val * 0.45)
	return int(round(base))


func _physics_process(delta: float) -> void:
	if not visible or _player == null or not is_instance_valid(_player) or not follow_enabled:
		return
	if _player.get("input_blocked") == true:
		_play("Idle", true)
		return

	_cd_timer = maxf(0.0, _cd_timer - delta)
	_bark_cd = maxf(0.0, _bark_cd - delta)

	# Snap near player if teleported across zones
	if global_position.distance_to(_player.global_position) > 26.0:
		global_position = _player.global_position + Vector3(-2.0, 0, 1.5)

	var target: Node3D = _find_enemy(11.0)
	if target != null:
		var d: float = global_position.distance_to(target.global_position)
		var dir: Vector3 = target.global_position - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			dir = dir.normalized()
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
		if d > 2.1:
			velocity = dir * 6.8
			_play("Running_A", true)
		else:
			velocity = Vector3.ZERO
			if _cd_timer <= 0.0:
				_cd_timer = attack_cooldown
				_play("1H_Melee_Attack_Slice_Diagonal", false)
				if target.has_method("apply_damage"):
					target.apply_damage(_get_scaled_damage(), 18.0, global_position, false)
				if _bark_cd <= 0.0 and randf() < 0.22:
					_bark_cd = 9.0
					bark.emit(["For the Sunbell!", "Watch your flank!", "Take that, bone-pile!"][randi() % 3], global_position + Vector3(0, 2.0, 0))
	else:
		var d_p: float = global_position.distance_to(_player.global_position)
		if d_p > 3.2:
			var dir: Vector3 = _player.global_position - global_position
			dir.y = 0.0
			if dir.length_squared() > 0.01:
				dir = dir.normalized()
				rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 9.0 * delta)
				velocity = dir * 7.2
			else:
				velocity = Vector3.ZERO
			_play("Running_A", true)
		else:
			velocity = Vector3.ZERO
			_play("Idle", true)

	move_and_slide()


func _find_enemy(max_d: float) -> Node3D:
	var best: Node3D = null
	var best_d: float = max_d
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node3D) or not is_instance_valid(e):
			continue
		if e.get("is_dead") == true or not e.is_visible_in_tree():
			continue
		var enemy_node: Node3D = e as Node3D
		var d: float = global_position.distance_to(enemy_node.global_position)
		if d < best_d:
			best_d = d
			best = enemy_node
	return best


func _play(clip: String, loop: bool) -> void:
	if _anim == null or not _anim.has_animation(clip):
		return
	if _current_anim == clip and _anim.is_playing() and loop:
		return
	var res: Animation = _anim.get_animation(clip)
	if res:
		res.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_anim.play(clip, 0.12)
	_current_anim = clip
