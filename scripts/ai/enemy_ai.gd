extends CharacterBody3D

## Commercial-grade Enemy & Boss AI driving real rigged KayKit Skeletons,
## sleek floating HP bar quads (no ugly floating text clutter!), real Death_A
## collapse animations, crimson telegraph rings, and Forgiving HP persistence.

signal died(enemy_node: Node3D, was_takedown: bool)
signal hp_changed(enemy_node: Node3D, current_hp: int, max_hp: int)
signal boss_phase_changed(enemy_name: String, phase: int)
signal summon_requested(pos: Vector3, rig_k: String, owner_zone: String)

const EnemyRigScript := preload("res://scripts/visuals/enemy_rig.gd")
const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")

@export var enemy_uid: String = ""
@export var enemy_name: String = "Crypt Skeleton"
@export var rig_kind: String = "skeleton"
@export var zone_id: String = "courtyard"
@export var max_hp: int = 120
@export var max_stagger: float = 55.0
@export var armor: float = 20.0
@export var is_spectral: bool = false
@export var is_boss: bool = false
@export var is_miniboss: bool = false
@export var is_ranged: bool = false
@export var drops_key: String = ""
@export var move_speed: float = 3.2
@export var aggro_range: float = 11.0
@export var attack_range: float = 2.3
@export var attack_damage: int = 14
@export var attack_windup: float = 0.65
@export var attack_cooldown: float = 1.65
@export var xp_reward: int = 45
@export var gold_reward: int = 25

var current_hp: int = 120
var current_stagger: float = 55.0
var is_dead: bool = false
var boss_phase: int = 1

var _player: Node3D = null
var _rig
var _state: String = "idle"
var _state_timer: float = 0.0
var _cd_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _spawn_pos: Vector3 = Vector3.ZERO

var _hp_bar_root: Node3D
var _hp_fill: MeshInstance3D
var _prompt_label: Label3D
var _telegraph_ring: MeshInstance3D
var _takedown_ring: MeshInstance3D
var _base_max_hp: int = 120
var _base_attack_damage: int = 14
var _base_attack_windup: float = 0.65
var _base_xp_reward: int = 45
var _base_gold_reward: int = 25
var _chill_timer: float = 0.0
var _chill_speed_mult: float = 1.0


func _ready() -> void:
	_spawn_pos = global_position
	_base_max_hp = max_hp
	_base_attack_damage = attack_damage
	_base_attack_windup = attack_windup
	_base_xp_reward = xp_reward
	_base_gold_reward = gold_reward
	current_hp = max_hp
	current_stagger = max_stagger
	_rig = EnemyRigScript.new()
	_rig.kind = rig_kind
	_rig.position = Vector3(0, -1.0 if not is_boss else -1.5, 0)
	add_child(_rig)
	_build_telegraph_decal()
	_build_takedown_ring()
	if not is_boss:
		_build_floating_hp_bar()
	_refresh_hp_bar()


func set_player_ref(player: Node3D) -> void:
	_player = player


func apply_scaling(hp_mult: float, dmg_mult: float, windup_mult: float, xp_mult: float, gold_mult: float, refill: bool = false) -> void:
	if _base_max_hp <= 0:
		_base_max_hp = max_hp
		_base_attack_damage = attack_damage
		_base_attack_windup = attack_windup
		_base_xp_reward = xp_reward
		_base_gold_reward = gold_reward
	max_hp = maxi(1, int(round(float(_base_max_hp) * hp_mult)))
	attack_damage = maxi(1, int(round(float(_base_attack_damage) * dmg_mult)))
	attack_windup = maxf(0.28, _base_attack_windup * windup_mult)
	xp_reward = maxi(1, int(round(float(_base_xp_reward) * xp_mult)))
	gold_reward = maxi(1, int(round(float(_base_gold_reward) * gold_mult)))
	if refill:
		current_hp = max_hp
	else:
		current_hp = mini(current_hp, max_hp)
	_refresh_hp_bar()


func apply_chill(duration: float, speed_mult: float = 0.60) -> void:
	if is_dead:
		return
	_chill_timer = maxf(_chill_timer, duration)
	_chill_speed_mult = minf(_chill_speed_mult, speed_mult)
	if _rig and _rig.has_method("set_chill_tint"):
		_rig.set_chill_tint(true)


func compute_boss_phase_for_hp(hp_val: int, max_hp_val: int) -> int:
	if not is_boss or hp_val <= 0 or max_hp_val <= 0:
		return 1
	if hp_val <= int(max_hp_val * 0.28):
		return 3
	if hp_val <= int(max_hp_val * 0.60):
		return 2
	return 1


func apply_persisted_hp(saved_hp: int) -> void:
	if saved_hp <= 0:
		is_dead = true
		current_hp = 0
		visible = false
		var col := get_node_or_null("CollisionShape3D")
		if col: col.disabled = true
	else:
		current_hp = mini(max_hp, saved_hp)
		if is_boss:
			boss_phase = compute_boss_phase_for_hp(current_hp, max_hp)
			if _rig:
				_rig.set_phase_2(boss_phase >= 2)
		_refresh_hp_bar()


func respawn_full() -> void:
	global_position = _spawn_pos
	is_dead = false
	current_hp = max_hp
	current_stagger = max_stagger
	boss_phase = 1
	_chill_timer = 0.0
	_chill_speed_mult = 1.0
	_state = "idle"
	_cd_timer = 0.0
	_state_timer = 0.0
	_knockback_vel = Vector3.ZERO
	if _rig:
		_rig.build(rig_kind)
	if _telegraph_ring: _telegraph_ring.visible = false
	if _takedown_ring: _takedown_ring.visible = false
	if _hp_bar_root: _hp_bar_root.visible = true
	visible = true
	var col := get_node_or_null("CollisionShape3D")
	if col: col.disabled = false
	_refresh_hp_bar()
	hp_changed.emit(self, current_hp, max_hp)


func can_be_taken_down() -> bool:
	if is_dead: return false
	return current_stagger <= 0.0 if is_boss else (current_stagger <= 0.0 or (float(current_hp) / float(max_hp)) <= 0.25)


func apply_damage(amount: int, stagger_dmg: float, from_pos: Vector3 = Vector3.ZERO, was_takedown: bool = false) -> void:
	if is_dead: return
	current_hp = maxi(0, current_hp - amount)
	current_stagger = maxf(0.0, current_stagger - stagger_dmg)
	if _rig: _rig.flash_hit()

	var burst_col := Color(0.68, 0.35, 1.0) if is_spectral else Color(0.95, 0.88, 0.72)
	SlashVFXScript.spawn_burst(get_parent(), global_position, burst_col, 7 if not was_takedown else 16, 4.2)

	if from_pos != Vector3.ZERO and not is_boss:
		var push := global_position - from_pos
		push.y = 0.0
		if push.length_squared() > 0.01:
			_knockback_vel = push.normalized() * 5.0

	if stagger_dmg >= 40.0 and not is_dead:
		_enter_stun(0.95)

	if is_boss and boss_phase == 1 and current_hp > 0 and current_hp <= int(max_hp * 0.60):
		boss_phase = 2
		if _rig: _rig.set_phase_2(true)
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, 0.0, Color(1.0, 0.16, 0.22), 5.6, true)
		summon_requested.emit(global_position + Vector3(-4.0, 0, 1.5), "wraith", zone_id)
		summon_requested.emit(global_position + Vector3(4.0, 0, 1.5), "wraith", zone_id)
		boss_phase_changed.emit(enemy_name, 2)
	elif is_boss and boss_phase == 2 and current_hp > 0 and current_hp <= int(max_hp * 0.28):
		boss_phase = 3
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, 0.0, Color(1.0, 0.35, 0.08), 6.8, true)
		boss_phase_changed.emit(enemy_name, 3)

	hp_changed.emit(self, current_hp, max_hp)

	if current_hp <= 0:
		is_dead = true
		if _telegraph_ring: _telegraph_ring.visible = false
		if _takedown_ring: _takedown_ring.visible = false
		if _hp_bar_root: _hp_bar_root.visible = false
		if _prompt_label: _prompt_label.visible = false
		var col := get_node_or_null("CollisionShape3D")
		if col: col.disabled = true
		if _rig: _rig.play_death()
		SlashVFXScript.spawn_burst(get_parent(), global_position, burst_col, 14, 5.2)
		died.emit(self, was_takedown)
		# Keep collapsed skeleton visible briefly like a real ARPG!
		get_tree().create_timer(2.4).timeout.connect(func() -> void:
			if is_dead and is_instance_valid(self):
				visible = false
		)
	else:
		_refresh_hp_bar()


func _physics_process(delta: float) -> void:
	if is_dead or _player == null or not is_instance_valid(_player):
		return
	if _player.get("is_dead") == true or _player.get("input_blocked") == true:
		_cancel_telegraph()
		if _rig: _rig.set_state("idle", 0.0)
		return

	_cd_timer = maxf(0.0, _cd_timer - delta)
	if _chill_timer > 0.0:
		_chill_timer -= delta
		if _chill_timer <= 0.0:
			_chill_speed_mult = 1.0
			if _rig and _rig.has_method("set_chill_tint"):
				_rig.set_chill_tint(false)
	_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, 10.0 * delta))

	var to_player := _player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	match _state:
		"stunned":
			_state_timer -= delta
			velocity = _knockback_vel
			if _rig: _rig.set_state("stunned", 0.0)
			if _state_timer <= 0.0: _state = "idle"
		"windup":
			_state_timer -= delta
			velocity = _knockback_vel * 0.15
			if _rig: _rig.set_state("windup", 0.0)
			if _telegraph_ring:
				var pulse := 0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.03)
				var base_r := 1.45 if is_ranged else (attack_range * 1.48 if (is_boss and boss_phase >= 2) else attack_range)
				var r := base_r * pulse
				_telegraph_ring.scale = Vector3(r, 1.0, r)
			if _state_timer <= 0.0: _execute_attack()
		"recover":
			_state_timer -= delta
			velocity = _knockback_vel
			if _rig: _rig.set_state("idle", 0.0)
			if _state_timer <= 0.0: _state = "chase"
		_:
			if dist <= attack_range and _cd_timer <= 0.0:
				_start_windup()
			elif dist <= aggro_range:
				_state = "chase"
				var dir := to_player.normalized()
				rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
				var spd_m := (1.34 if (is_boss and boss_phase >= 3) else (1.28 if (is_boss and boss_phase >= 2) else 1.0)) * _chill_speed_mult
				velocity = dir * move_speed * spd_m + _knockback_vel
				if _rig: _rig.set_state("chase", 1.0)
			else:
				_state = "idle"
				velocity = _knockback_vel
				if _rig: _rig.set_state("idle", 0.0)

	move_and_slide()
	if _takedown_ring and _takedown_ring.visible:
		var tp := 0.90 + 0.14 * sin(Time.get_ticks_msec() * 0.012)
		_takedown_ring.scale = Vector3(tp, 0.25, tp)


func _start_windup() -> void:
	_state = "windup"
	_state_timer = attack_windup * (0.80 if (is_boss and boss_phase >= 2) else 1.0)
	if _telegraph_ring:
		_telegraph_ring.visible = true
		var r := 1.45 if is_ranged else attack_range * (1.48 if (is_boss and boss_phase >= 2) else 1.0)
		_telegraph_ring.scale = Vector3(r, 1.0, r)


func _execute_attack() -> void:
	if _telegraph_ring: _telegraph_ring.visible = false
	if is_ranged and _player != null:
		var dir := (_player.global_position - global_position).normalized()
		var shot := Area3D.new()
		shot.set_script(ProjectileScript)
		var col := Color(0.75, 0.35, 1.0) if is_spectral else Color(1.0, 0.42, 0.18)
		shot.setup(dir, 12.5, attack_damage, true, enemy_name, col, "magic" if is_spectral else "arrow")
		get_parent().add_child(shot)
		shot.global_position = global_position + Vector3(0, 0.85, 0)
		_cd_timer = attack_cooldown * 1.15
		_state = "recover"
		_state_timer = 0.45
		return
	var hit_r := attack_range * (1.58 if (is_boss and boss_phase >= 2) else 1.15)
	if is_boss:
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, Color(1.0, 0.22, 0.24), hit_r, true)
	if global_position.distance_to(_player.global_position) <= hit_r and _player.has_method("take_damage"):
		_player.take_damage(attack_damage + (7 * (boss_phase - 1) if is_boss else 0), enemy_name)
	_cd_timer = attack_cooldown * (0.70 if (is_boss and boss_phase >= 3) else (0.80 if (is_boss and boss_phase >= 2) else 1.0))
	_state = "recover"
	_state_timer = 0.35


func _enter_stun(duration: float) -> void:
	_cancel_telegraph()
	_state = "stunned"
	_state_timer = duration


func _cancel_telegraph() -> void:
	if _telegraph_ring: _telegraph_ring.visible = false


func _build_takedown_ring() -> void:
	_takedown_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	var base_r := 1.85 if is_boss else 0.98
	tm.inner_radius = base_r * 0.82
	tm.outer_radius = base_r
	tm.rings = 28
	tm.ring_segments = 8
	_takedown_ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.84, 0.22, 0.92)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.78, 0.16)
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_takedown_ring.material_override = mat
	_takedown_ring.position = Vector3(0, -0.92 if not is_boss else -1.42, 0)
	_takedown_ring.scale = Vector3(1.0, 0.25, 1.0)
	_takedown_ring.visible = false
	add_child(_takedown_ring)


func _build_telegraph_decal() -> void:
	_telegraph_ring = MeshInstance3D.new()
	if is_ranged:
		# Subtle foot charge glow instead of a giant 19m solid red disk!
		var torus := TorusMesh.new()
		torus.inner_radius = 0.78
		torus.outer_radius = 1.0
		torus.rings = 24
		_telegraph_ring.mesh = torus
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.48, 0.16, 0.75)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.42, 0.12)
		mat.emission_energy_multiplier = 1.8
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_telegraph_ring.material_override = mat
	else:
		# Soft translucent interior + crisp crimson rim ring for melee/boss slams
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.90
		torus.outer_radius = 1.0
		torus.rings = 32
		rim.mesh = torus
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.20, 0.24, 0.80)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.16, 0.20)
		rmat.emission_energy_multiplier = 1.5
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rim.material_override = rmat
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.0
		cyl.bottom_radius = 1.0
		cyl.height = 0.03
		cyl.radial_segments = 32
		_telegraph_ring.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.12, 0.18, 0.24)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_telegraph_ring.material_override = mat
		_telegraph_ring.add_child(rim)
	_telegraph_ring.position = Vector3(0, -0.95 if not is_boss else -1.45, 0)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)


func _build_floating_hp_bar() -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0, 1.85, 0)
	add_child(_hp_bar_root)

	var bg := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(1.25, 0.16)
	bg.mesh = bq
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.05, 0.04, 0.08, 0.88)
	bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.no_depth_test = true
	bg.material_override = bmat
	_hp_bar_root.add_child(bg)

	_hp_fill = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(1.16, 0.10)
	_hp_fill.mesh = fq
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.68, 0.34, 1.0) if is_spectral else Color(0.92, 0.22, 0.26)
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.no_depth_test = true
	_hp_fill.material_override = fmat
	_hp_bar_root.add_child(_hp_fill)

	_prompt_label = Label3D.new()
	_prompt_label.position = Vector3(0, 2.25, 0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.font_size = 34
	_prompt_label.pixel_size = 0.007
	_prompt_label.modulate = Color(1.0, 0.86, 0.24)
	_prompt_label.outline_size = 8
	_prompt_label.text = "[E] TAKEDOWN"
	_prompt_label.visible = false
	add_child(_prompt_label)


func _refresh_hp_bar() -> void:
	if _hp_fill:
		var pct := clampf(float(current_hp) / float(maxi(1, max_hp)), 0.02, 1.0)
		_hp_fill.scale.x = pct
	var ready_td := can_be_taken_down()
	if _prompt_label:
		_prompt_label.visible = ready_td
	if _takedown_ring:
		_takedown_ring.visible = ready_td
