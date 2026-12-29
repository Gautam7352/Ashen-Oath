extends CharacterBody3D

## Commercial-grade Enemy & Boss AI driving real rigged KayKit Skeletons,
## exact-radius telegraph decals with inner fill timing & ranged aim lines,
## multi-phase boss choreography, difficulty/NG+ scaling, stagger breaks,
## separation steering, chill/slow debuff, takedown ring, and leak-free death cleanup.

signal died(enemy_node: Node3D, was_takedown: bool)
signal hp_changed(enemy_node: Node3D, current_hp: int, max_hp: int)
signal boss_phase_changed(enemy_name: String, phase: int)
signal summon_requested(pos: Vector3, rig_k: String, owner_zone: String)

const EnemyRigScript := preload("res://scripts/visuals/enemy_rig.gd")
const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")

const MELEE_CONE_COS: float = 0.4226 # cos(65 deg) -> 130-degree forward melee cone
const WINDUP_AIM_LOCK_RATIO: float = 0.65
const PHASE_2_THRESHOLD: float = 0.60
const PHASE_3_THRESHOLD: float = 0.28
const PHASE_ROAR_DURATION: float = 0.80
const SEPARATION_RADIUS: float = 1.65

const BOSS_HP_MULTS: Dictionary = {
	"boss_warden": 6.6,
	"boss_matriarch": 6.4,
	"boss_corsair": 6.2,
	"boss_vaelor": 6.0,
	"boss_sovereign": 5.8,
}
const BOSS_ARMOR_BONUSES: Dictionary = {
	"boss_warden": 12.0,
	"boss_matriarch": 14.0,
	"boss_corsair": 16.0,
	"boss_vaelor": 18.0,
	"boss_sovereign": 20.0,
}
const BOSS_STAGGER_IMMUNITY_SEC: float = 4.5
const REGULAR_HP_MULT: float = 1.35
const XP_REWARD_MULT: float = 3.0

static var _summon_seq: int = 0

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
var is_summon: bool = false
var boss_phase: int = 1

var _player: Node3D = null
var _rig = null
var _state: String = "idle"
var _state_timer: float = 0.0
var _cd_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _spawn_pos: Vector3 = Vector3.ZERO
var _boss_scaled: bool = false
var _xp_scaled: bool = false

# Base stats captured after initial boss/XP tuning so Difficulty/NG+ apply_scaling() layers cleanly
var _base_max_hp: int = 120
var _base_attack_damage: int = 14
var _base_attack_windup: float = 0.65
var _base_xp_reward: int = 45
var _base_gold_reward: int = 25

# Attack telegraph & pattern state
var _windup_total: float = 0.65
var _active_hit_r: float = 2.6
var _active_is_aoe: bool = false
var _active_is_volley: bool = false
var _locked_aim_dir: Vector3 = Vector3.FORWARD
var _aim_locked: bool = false
var _boss_pattern_idx: int = 0
var _phase_invuln_timer: float = 0.0
var _stagger_immune_timer: float = 0.0
var _hitstop_timer: float = 0.0

# Slow / chill debuff state (frost_step affix, apply_slow, apply_chill)
var _slow_mult: float = 1.0
var _slow_timer: float = 0.0

# Staggered boss summon emission so same-ms spawns never collide in save store
var _pending_summons: Array[Dictionary] = []
var _summon_delay_timer: float = 0.0

# Float countdown replacing dangling create_timer() lambda
var _death_hide_timer: float = -1.0

# Visual nodes
var _hp_bar_root: Node3D = null
var _hp_fill: MeshInstance3D = null
var _prompt_label: Label3D = null
var _takedown_ring: MeshInstance3D = null
var _telegraph_root: Node3D = null
var _telegraph_rim: MeshInstance3D = null
var _telegraph_rim_mat: StandardMaterial3D = null
var _telegraph_fill: MeshInstance3D = null
var _telegraph_fill_mat: StandardMaterial3D = null
var _cone_indicator: MeshInstance3D = null
var _cone_mat: StandardMaterial3D = null
var _aim_line: MeshInstance3D = null
var _aim_line_mat: StandardMaterial3D = null
var _slow_ring: MeshInstance3D = null
var _interrupt_label: Label3D = null
var _interrupt_timer: float = 0.0


static func next_summon_uid() -> String:
	_summon_seq += 1
	return "boss_summon_%d_%d" % [Time.get_ticks_msec(), _summon_seq]


static func get_summon_stats(boss: Node3D) -> Dictionary:
	var b_kind: String = String(boss.get("rig_kind")) if boss != null else "boss_warden"
	var b_name: String = String(boss.get("enemy_name")) if boss != null else "Warden"
	var b_hp: int = int(boss.get("max_hp")) if boss != null else 1000
	var b_dmg: int = int(boss.get("attack_damage")) if boss != null else 24
	var label: String = "Spectral Shade"
	match b_kind:
		"boss_warden": label = "Warden's Shade"
		"boss_matriarch": label = "Brood Wisp"
		"boss_corsair": label = "Drowned Deckhand"
		"boss_vaelor": label = "Choir Phantom"
		"boss_sovereign": label = "Hollow Remnant"
		_: label = "%s's Shade" % b_name.split(" ")[0]
	return {
		"name": label,
		"max_hp": clampi(int(round(float(b_hp) * 0.042)), 95, 420),
		"attack_damage": maxi(14, int(round(float(b_dmg) * 0.58))),
		"max_stagger": 42.0,
		"xp_reward": maxi(30, int(round(float(b_hp) * 0.01))),
		"gold_reward": maxi(15, int(round(float(b_hp) * 0.005))),
	}


func _ready() -> void:
	_spawn_pos = global_position
	if not _boss_scaled:
		if is_boss:
			_apply_boss_hp_scaling()
		elif not is_summon:
			_boss_scaled = true
			max_hp = maxi(max_hp, int(round(float(max_hp) * REGULAR_HP_MULT)))
	if not _xp_scaled:
		_xp_scaled = true
		xp_reward = maxi(xp_reward, int(round(float(xp_reward) * XP_REWARD_MULT)))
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
	_build_interrupt_label()
	_refresh_hp_bar()


func _apply_boss_hp_scaling() -> void:
	_boss_scaled = true
	var mult: float = float(BOSS_HP_MULTS.get(rig_kind, 6.0))
	max_hp = maxi(max_hp, int(round(float(max_hp) * mult)))
	armor += float(BOSS_ARMOR_BONUSES.get(rig_kind, 12.0))
	max_stagger = maxf(max_stagger, max_stagger * 1.55)
	attack_cooldown = minf(attack_cooldown, 1.35)


func _exit_tree() -> void:
	_pending_summons.clear()
	_death_hide_timer = -1.0


func set_player_ref(player: Node3D) -> void:
	_player = player


func apply_slow(mult: float, duration: float) -> void:
	if is_dead:
		return
	var clamped_mult: float = clampf(mult, 0.25, 1.0)
	if _slow_timer <= 0.0 or clamped_mult <= _slow_mult:
		_slow_mult = clamped_mult
	_slow_timer = maxf(_slow_timer, maxf(0.1, duration))
	_ensure_slow_ring()
	if _slow_ring:
		_slow_ring.visible = true
	if _rig and _rig.has_method("set_chill_tint"):
		_rig.set_chill_tint(true)


func apply_chill(duration: float, speed_mult: float = 0.60) -> void:
	apply_slow(speed_mult, duration)


func apply_hitstop(duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	_hitstop_timer = maxf(_hitstop_timer, duration)


func apply_scaling(hp_mult: float, dmg_mult: float, windup_mult: float, xp_mult: float, gold_mult: float, refill: bool = false) -> void:
	if _base_max_hp <= 0:
		_base_max_hp = max_hp
		_base_attack_damage = attack_damage
		_base_attack_windup = attack_windup
		_base_xp_reward = xp_reward
		_base_gold_reward = gold_reward
	max_hp = maxi(1, int(round(float(_base_max_hp) * hp_mult)))
	attack_damage = maxi(1, int(round(float(_base_attack_damage) * dmg_mult)))
	attack_windup = maxf(0.32, _base_attack_windup * windup_mult)
	xp_reward = maxi(1, int(round(float(_base_xp_reward) * xp_mult)))
	gold_reward = maxi(1, int(round(float(_base_gold_reward) * gold_mult)))
	if refill:
		current_hp = max_hp
	else:
		current_hp = mini(current_hp, max_hp)
	_refresh_hp_bar()


func compute_boss_phase_for_hp(hp_val: int, max_hp_val: int) -> int:
	if not is_boss or hp_val <= 0 or max_hp_val <= 0:
		return 1
	var pct: float = float(hp_val) / float(max_hp_val)
	if pct <= PHASE_3_THRESHOLD:
		return 3
	if pct <= PHASE_2_THRESHOLD:
		return 2
	return 1


func apply_persisted_hp(saved_hp: int) -> void:
	if saved_hp <= 0:
		is_dead = true
		current_hp = 0
		visible = false
		_cancel_telegraph()
		if _takedown_ring:
			_takedown_ring.visible = false
		var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col:
			col.disabled = true
	else:
		current_hp = mini(max_hp, saved_hp)
		if is_boss:
			boss_phase = compute_boss_phase_for_hp(current_hp, max_hp)
			if _rig:
				_rig.set_phase_2(boss_phase >= 2)
			_update_telegraph_tint()
		_refresh_hp_bar()


func cleanup_summons() -> void:
	if not is_inside_tree():
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e):
			continue
		var uid: String = String(e.get("enemy_uid"))
		var same_zone: bool = (String(e.get("zone_id")) == zone_id)
		var marked: bool = (e.get("is_summon") == true) or e.has_meta("is_summon") or uid.begins_with("boss_summon_")
		if same_zone and marked:
			e.queue_free()


func respawn_full() -> void:
	if is_boss:
		cleanup_summons()
	global_position = _spawn_pos
	is_dead = false
	current_hp = max_hp
	current_stagger = max_stagger
	boss_phase = 1
	_boss_pattern_idx = 0
	_state = "idle"
	_cd_timer = 0.0
	_state_timer = 0.0
	_phase_invuln_timer = 0.0
	_stagger_immune_timer = 0.0
	_hitstop_timer = 0.0
	_slow_timer = 0.0
	_slow_mult = 1.0
	_death_hide_timer = -1.0
	_interrupt_timer = 0.0
	_pending_summons.clear()
	_knockback_vel = Vector3.ZERO
	if _rig:
		_rig.build(rig_kind)
		if _rig.has_method("set_chill_tint"):
			_rig.set_chill_tint(false)
	_cancel_telegraph()
	if _slow_ring:
		_slow_ring.visible = false
	if _takedown_ring:
		_takedown_ring.visible = false
	if _interrupt_label:
		_interrupt_label.visible = false
	if _hp_bar_root:
		_hp_bar_root.visible = true
	visible = true
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col:
		col.disabled = false
	_refresh_hp_bar()
	hp_changed.emit(self, current_hp, max_hp)


func can_be_taken_down() -> bool:
	if is_dead:
		return false
	return current_stagger <= 0.0 if is_boss else (current_stagger <= 0.0 or (float(current_hp) / float(maxi(1, max_hp))) <= 0.25)


func apply_damage(amount: int, stagger_dmg: float, from_pos: Vector3 = Vector3.ZERO, was_takedown: bool = false) -> void:
	if is_dead:
		return
	if _phase_invuln_timer > 0.0:
		return

	current_hp = maxi(0, current_hp - amount)
	if not (is_boss and _stagger_immune_timer > 0.0):
		current_stagger = maxf(0.0, current_stagger - stagger_dmg)
	if _rig:
		_rig.flash_hit()

	var burst_col: Color = Color(0.68, 0.35, 1.0) if is_spectral else Color(0.95, 0.88, 0.72)
	if get_parent() != null:
		SlashVFXScript.spawn_burst(get_parent(), global_position, burst_col, 7 if not was_takedown else 16, 4.2)

	if from_pos != Vector3.ZERO and not is_boss:
		var push: Vector3 = global_position - from_pos
		push.y = 0.0
		if push.length_squared() > 0.01:
			_knockback_vel = push.normalized() * 5.0

	if current_stagger <= 0.0 and not is_dead and not (is_boss and _stagger_immune_timer > 0.0):
		var was_windup: bool = (_state == "windup")
		_enter_stun(1.15 if is_boss else 1.05)
		current_stagger = max_stagger
		if is_boss:
			_stagger_immune_timer = BOSS_STAGGER_IMMUNITY_SEC
		if was_windup:
			_show_interrupt_callout()

	if is_boss and boss_phase == 1 and current_hp > 0 and current_hp <= int(float(max_hp) * PHASE_2_THRESHOLD):
		_trigger_boss_phase(2)
	elif is_boss and boss_phase == 2 and current_hp > 0 and current_hp <= int(float(max_hp) * PHASE_3_THRESHOLD):
		_trigger_boss_phase(3)

	hp_changed.emit(self, current_hp, max_hp)

	if current_hp <= 0:
		is_dead = true
		_cancel_telegraph()
		_pending_summons.clear()
		if _slow_ring:
			_slow_ring.visible = false
		if _takedown_ring:
			_takedown_ring.visible = false
		if _hp_bar_root:
			_hp_bar_root.visible = false
		if _prompt_label:
			_prompt_label.visible = false
		var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col:
			col.disabled = true
		if _rig:
			_rig.play_death()
		if get_parent() != null:
			SlashVFXScript.spawn_burst(get_parent(), global_position, burst_col, 14, 5.2)
		died.emit(self, was_takedown)
		_death_hide_timer = 2.4
	else:
		_refresh_hp_bar()


func _trigger_boss_phase(new_phase: int) -> void:
	boss_phase = new_phase
	_cancel_telegraph()
	_state = "phase_roar"
	_state_timer = PHASE_ROAR_DURATION
	_phase_invuln_timer = PHASE_ROAR_DURATION
	_stagger_immune_timer = maxf(_stagger_immune_timer, PHASE_ROAR_DURATION + 1.5)
	_cd_timer = 0.35
	if _rig:
		_rig.set_phase_2(true)
	_update_telegraph_tint()

	var arc_col: Color = Color(1.0, 0.16, 0.22) if new_phase == 2 else Color(1.0, 0.42, 0.08)
	var arc_r: float = 5.6 if new_phase == 2 else 6.8
	if get_parent() != null:
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, 0.0, arc_col, arc_r, true)
		SlashVFXScript.spawn_burst(get_parent(), global_position, arc_col, 14, 5.5)

	if new_phase == 2:
		summon_requested.emit(global_position + Vector3(-4.0, 0.0, 1.5), "wraith", zone_id)
		_pending_summons.append({"pos": global_position + Vector3(4.0, 0.0, 1.5), "rig": "wraith", "zone": zone_id})
		_summon_delay_timer = 0.08

	boss_phase_changed.emit(enemy_name, new_phase)


func _show_interrupt_callout() -> void:
	if _interrupt_label:
		_interrupt_label.visible = true
		_interrupt_label.position = Vector3(0.0, 2.75 if is_boss else 2.35, 0.0)
		_interrupt_timer = 0.9
	if get_parent() != null:
		SlashVFXScript.spawn_burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(1.0, 0.88, 0.22), 10, 4.0)


func _process(delta: float) -> void:
	if _death_hide_timer > 0.0:
		_death_hide_timer -= delta
		if _death_hide_timer <= 0.0:
			_death_hide_timer = -1.0
			if is_dead:
				visible = false

	if _interrupt_timer > 0.0:
		_interrupt_timer -= delta
		if _interrupt_label:
			_interrupt_label.position.y += delta * 1.15
		if _interrupt_timer <= 0.0 and _interrupt_label:
			_interrupt_label.visible = false

	if _pending_summons.size() > 0:
		_summon_delay_timer -= delta
		if _summon_delay_timer <= 0.0:
			var req: Dictionary = _pending_summons.pop_front()
			summon_requested.emit(req["pos"], String(req["rig"]), String(req["zone"]))
			_summon_delay_timer = 0.08


func _physics_process(delta: float) -> void:
	if is_dead or _player == null or not is_instance_valid(_player):
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	if _phase_invuln_timer > 0.0:
		_phase_invuln_timer = maxf(0.0, _phase_invuln_timer - delta)

	if _stagger_immune_timer > 0.0:
		_stagger_immune_timer = maxf(0.0, _stagger_immune_timer - delta)

	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
		if _slow_timer <= 0.0:
			_slow_mult = 1.0
			if _slow_ring:
				_slow_ring.visible = false
			if _rig and _rig.has_method("set_chill_tint"):
				_rig.set_chill_tint(false)

	if _player.get("is_dead") == true or _player.get("input_blocked") == true:
		_cancel_telegraph()
		if _rig:
			_rig.set_state("idle", 0.0)
		return

	_cd_timer = maxf(0.0, _cd_timer - delta)
	_knockback_vel = Vector3.ZERO if is_boss else _knockback_vel.lerp(Vector3.ZERO, minf(1.0, 10.0 * delta))

	var to_player: Vector3 = _player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	match _state:
		"phase_roar":
			_state_timer -= delta
			velocity = Vector3.ZERO
			if _rig:
				_rig.set_state("idle", 0.0)
			if _state_timer <= 0.0:
				_state = "chase"
		"stunned":
			_state_timer -= delta
			velocity = Vector3.ZERO if is_boss else _knockback_vel
			if _rig:
				_rig.set_state("stunned", 0.0)
			if _state_timer <= 0.0:
				_state = "idle"
				if is_boss:
					_stagger_immune_timer = maxf(_stagger_immune_timer, BOSS_STAGGER_IMMUNITY_SEC)
		"windup":
			_state_timer -= delta
			velocity = _knockback_vel * 0.15
			if _rig:
				_rig.set_state("windup", 0.0)
			var progress: float = 1.0 - clampf(_state_timer / maxf(0.01, _windup_total), 0.0, 1.0)
			if not _aim_locked:
				if progress >= WINDUP_AIM_LOCK_RATIO:
					_aim_locked = true
				elif dist > 0.05:
					var desired_dir: Vector3 = to_player.normalized()
					var cur_ang: float = atan2(_locked_aim_dir.x, _locked_aim_dir.z)
					var tgt_ang: float = atan2(desired_dir.x, desired_dir.z)
					var next_ang: float = lerp_angle(cur_ang, tgt_ang, 6.0 * delta)
					_locked_aim_dir = Vector3(sin(next_ang), 0.0, cos(next_ang))
					rotation.y = next_ang
			_update_telegraph_visual(progress)
			if _state_timer <= 0.0:
				_execute_attack()
		"recover":
			_state_timer -= delta
			velocity = _knockback_vel
			if _rig:
				_rig.set_state("idle", 0.0)
			if _state_timer <= 0.0:
				_state = "chase"
		_:
			var engage_range: float = attack_range
			if is_boss and boss_phase >= 2 and (_boss_pattern_idx % 3) == 2 and rig_kind != "boss_warden":
				engage_range = maxf(attack_range, 8.5)
			if dist <= engage_range and _cd_timer <= 0.0:
				_start_windup(to_player)
			elif dist <= aggro_range:
				_state = "chase"
				var dir: Vector3 = to_player.normalized() if dist > 0.01 else Vector3.FORWARD
				rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
				var spd_m: float = 1.0
				if is_boss:
					spd_m = 1.34 if boss_phase >= 3 else (1.22 if boss_phase >= 2 else 1.0)
				var sep: Vector3 = _compute_separation()
				velocity = dir * move_speed * spd_m * _slow_mult + sep + _knockback_vel
				if _rig:
					_rig.set_state("chase", 1.0)
			else:
				_state = "idle"
				velocity = _knockback_vel
				if _rig:
					_rig.set_state("idle", 0.0)

	move_and_slide()
	if _takedown_ring and _takedown_ring.visible:
		var tp := 0.90 + 0.14 * sin(Time.get_ticks_msec() * 0.012)
		_takedown_ring.scale = Vector3(tp, 0.25, tp)


func _compute_separation() -> Vector3:
	if is_boss or not is_inside_tree():
		return Vector3.ZERO
	var push: Vector3 = Vector3.ZERO
	var sep_r_sq: float = SEPARATION_RADIUS * SEPARATION_RADIUS
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not (e is Node3D) or not is_instance_valid(e):
			continue
		if e.get("is_dead") == true or not e.is_visible_in_tree():
			continue
		var diff: Vector3 = global_position - (e as Node3D).global_position
		diff.y = 0.0
		var d_sq: float = diff.length_squared()
		if d_sq > 0.001 and d_sq < sep_r_sq:
			var d: float = sqrt(d_sq)
			push += (diff / d) * ((SEPARATION_RADIUS - d) / SEPARATION_RADIUS)
	return push.limit_length(1.8) * 2.2


func _start_windup(to_player: Vector3) -> void:
	_state = "windup"
	_aim_locked = false
	_locked_aim_dir = to_player.normalized() if to_player.length_squared() > 0.001 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	rotation.y = atan2(_locked_aim_dir.x, _locked_aim_dir.z)

	_active_is_aoe = false
	_active_is_volley = false

	var windup_mult: float = 1.0
	if is_boss:
		windup_mult = 0.78 if boss_phase >= 3 else (0.88 if boss_phase >= 2 else 1.0)

	if is_ranged:
		_active_hit_r = 1.0
		_windup_total = maxf(0.65, attack_windup * windup_mult)
	elif is_boss:
		var pattern_count: int = 3 if boss_phase >= 2 else 2
		var pat: int = _boss_pattern_idx % pattern_count
		if pat == 0:
			_active_is_aoe = true
			_active_hit_r = attack_range * (1.28 if boss_phase >= 2 else 1.05)
			_windup_total = maxf(0.75, maxf(0.85, attack_windup) * windup_mult)
		elif pat == 1:
			_active_is_aoe = false
			_active_hit_r = attack_range * (1.22 if boss_phase >= 2 else 1.0)
			_windup_total = maxf(0.65, maxf(0.75, attack_windup) * windup_mult)
		else:
			if rig_kind == "boss_warden":
				_active_is_aoe = true
				_active_hit_r = attack_range * 1.40
				_windup_total = maxf(0.75, 0.90 * windup_mult)
			else:
				_active_is_volley = true
				_active_hit_r = 1.85
				_windup_total = maxf(0.65, 0.78 * windup_mult)
	else:
		_active_is_aoe = false
		_active_hit_r = attack_range * 1.15
		var floor_w: float = 0.65 if is_miniboss else 0.55
		_windup_total = maxf(floor_w, attack_windup)

	_state_timer = _windup_total
	_update_telegraph_tint()
	if _telegraph_root:
		_telegraph_root.visible = true
		_update_telegraph_visual(0.0)


func _execute_attack() -> void:
	_cancel_telegraph()
	if is_ranged and _player != null:
		_spawn_projectile(_locked_aim_dir, 12.5, attack_damage, Color(0.75, 0.35, 1.0) if is_spectral else Color(1.0, 0.42, 0.18))
		_cd_timer = attack_cooldown * 1.15
		_state = "recover"
		_state_timer = 0.45
		return

	if _active_is_volley:
		_execute_boss_volley()
		_boss_pattern_idx += 1
		_cd_timer = 0.85 if boss_phase >= 3 else (1.05 if boss_phase >= 2 else 1.35)
		_state = "recover"
		_state_timer = 0.35
		return

	var hit_r: float = _active_hit_r
	var arc_col: Color = Color(1.0, 0.42, 0.08) if (is_boss and boss_phase >= 3) else Color(1.0, 0.22, 0.24)
	if is_boss and get_parent() != null:
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, arc_col, hit_r, _active_is_aoe)

	if _player != null and _player.has_method("take_damage"):
		var to_p: Vector3 = _player.global_position - global_position
		to_p.y = 0.0
		var d: float = to_p.length()
		var inside_hit: bool = (d <= hit_r)
		if inside_hit and not _active_is_aoe and d > 0.75:
			var dot: float = _locked_aim_dir.dot(to_p / d)
			if dot < MELEE_CONE_COS:
				inside_hit = false
		if inside_hit:
			var dmg: int = attack_damage + (7 * (boss_phase - 1) if is_boss else 0)
			_player.take_damage(dmg, enemy_name)

	if is_boss:
		_boss_pattern_idx += 1
		_cd_timer = 0.85 if boss_phase >= 3 else (1.05 if boss_phase >= 2 else 1.35)
		_state_timer = 0.30
	else:
		_cd_timer = attack_cooldown
		_state_timer = 0.35
	_state = "recover"


func _execute_boss_volley() -> void:
	var base_ang: float = atan2(_locked_aim_dir.x, _locked_aim_dir.z)
	var dmg: int = int(round(float(attack_damage) * (0.82 if boss_phase >= 3 else 0.72)))
	var offsets: Array[float] = [-0.42, 0.0, 0.42]
	var spd: float = 11.4
	var col: Color = Color(1.0, 0.38, 0.16)
	match rig_kind:
		"boss_matriarch":
			offsets = [-0.45, 0.0, 0.45]
			col = Color(0.32, 0.98, 0.42)
			spd = 11.0
		"boss_corsair":
			offsets = [-0.36, 0.0, 0.36]
			col = Color(0.28, 0.88, 1.0)
			spd = 12.2
		"boss_vaelor":
			offsets = [-0.72, -0.24, 0.24, 0.72]
			col = Color(0.95, 0.82, 0.28)
			spd = 11.5
		"boss_sovereign":
			offsets = [-0.82, -0.41, 0.0, 0.41, 0.82]
			col = Color(0.92, 0.32, 1.0)
			spd = 11.8
	for off in offsets:
		var ang: float = base_ang + off
		var dir := Vector3(sin(ang), 0.0, cos(ang))
		_spawn_projectile(dir, spd, dmg, col)
	if get_parent() != null:
		SlashVFXScript.spawn_burst(get_parent(), global_position + Vector3(0, 0.85, 0), col, 10, 4.0)


func _spawn_projectile(dir: Vector3, spd: float, dmg: int, col: Color) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var shot := Area3D.new()
	shot.set_script(ProjectileScript)
	shot.setup(dir, spd, dmg, true, enemy_name, col, _player)
	parent_node.add_child(shot)
	shot.global_position = global_position + Vector3(0.0, 0.85, 0.0)


func _enter_stun(duration: float) -> void:
	_cancel_telegraph()
	_state = "stunned"
	_state_timer = duration


func _cancel_telegraph() -> void:
	if _telegraph_root:
		_telegraph_root.visible = false


func _update_telegraph_tint() -> void:
	var is_p3: bool = (is_boss and boss_phase >= 3)
	var rim_col: Color = Color(1.0, 0.48, 0.16, 0.82) if is_ranged else (Color(1.0, 0.44, 0.08, 0.92) if is_p3 else Color(1.0, 0.20, 0.24, 0.86))
	var fill_col: Color = Color(1.0, 0.38, 0.06, 0.34) if is_p3 else Color(0.96, 0.14, 0.20, 0.28)
	if _telegraph_rim_mat:
		_telegraph_rim_mat.albedo_color = rim_col
		_telegraph_rim_mat.emission = Color(rim_col.r, rim_col.g, rim_col.b)
		_telegraph_rim_mat.emission_energy_multiplier = 2.2 if is_p3 else 1.6
	if _telegraph_fill_mat:
		_telegraph_fill_mat.albedo_color = fill_col
	if _cone_mat:
		_cone_mat.albedo_color = Color(rim_col.r, rim_col.g, rim_col.b, 0.55)
		_cone_mat.emission = Color(rim_col.r, rim_col.g, rim_col.b)
	if _aim_line_mat:
		var line_col: Color = Color(0.76, 0.36, 1.0, 0.42) if is_spectral else Color(1.0, 0.46, 0.16, 0.40)
		_aim_line_mat.albedo_color = line_col
		_aim_line_mat.emission = Color(line_col.r, line_col.g, line_col.b)


func _update_telegraph_visual(progress: float) -> void:
	if _telegraph_root == null:
		return
	var clamped_p: float = clampf(progress, 0.0, 1.0)
	if is_ranged or _active_is_volley:
		var ring_r: float = _active_hit_r
		if _telegraph_rim:
			_telegraph_rim.visible = true
			_telegraph_rim.scale = Vector3(ring_r, 1.0, ring_r)
		if _telegraph_fill:
			_telegraph_fill.visible = true
			var fr: float = maxf(0.08, ring_r * clamped_p)
			_telegraph_fill.scale = Vector3(fr, 1.0, fr)
		if _cone_indicator:
			_cone_indicator.visible = false
		if _aim_line:
			_aim_line.visible = true
			var line_len: float = attack_range if is_ranged else 9.0
			_aim_line.scale = Vector3(1.0, 1.0, line_len)
			_aim_line.position = Vector3(0.0, 0.15, line_len * 0.5)
	else:
		if _telegraph_rim:
			_telegraph_rim.visible = true
			_telegraph_rim.scale = Vector3(_active_hit_r, 1.0, _active_hit_r)
		if _telegraph_fill:
			_telegraph_fill.visible = true
			var fr: float = maxf(0.08, _active_hit_r * clamped_p)
			_telegraph_fill.scale = Vector3(fr, 1.0, fr)
		if _aim_line:
			_aim_line.visible = false
		if _cone_indicator:
			_cone_indicator.visible = not _active_is_aoe
			if _cone_indicator.visible:
				_cone_indicator.scale = Vector3(1.0, 1.0, _active_hit_r)
				_cone_indicator.position = Vector3(0.0, 0.04, _active_hit_r * 0.5)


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
	_telegraph_root = Node3D.new()
	_telegraph_root.position = Vector3(0.0, -0.95 if not is_boss else -1.45, 0.0)
	_telegraph_root.visible = false
	add_child(_telegraph_root)

	_telegraph_rim = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	torus.rings = 32
	_telegraph_rim.mesh = torus
	_telegraph_rim_mat = StandardMaterial3D.new()
	_telegraph_rim_mat.albedo_color = Color(1.0, 0.20, 0.24, 0.86)
	_telegraph_rim_mat.emission_enabled = true
	_telegraph_rim_mat.emission = Color(1.0, 0.16, 0.20)
	_telegraph_rim_mat.emission_energy_multiplier = 1.6
	_telegraph_rim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_rim.material_override = _telegraph_rim_mat
	_telegraph_root.add_child(_telegraph_rim)

	_telegraph_fill = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.025
	cyl.radial_segments = 32
	_telegraph_fill.mesh = cyl
	_telegraph_fill_mat = StandardMaterial3D.new()
	_telegraph_fill_mat.albedo_color = Color(0.96, 0.14, 0.20, 0.28)
	_telegraph_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_fill.material_override = _telegraph_fill_mat
	_telegraph_root.add_child(_telegraph_fill)

	_cone_indicator = MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.28, 0.03, 1.0)
	_cone_indicator.mesh = cbox
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.albedo_color = Color(1.0, 0.28, 0.24, 0.55)
	_cone_mat.emission_enabled = true
	_cone_mat.emission = Color(1.0, 0.20, 0.20)
	_cone_mat.emission_energy_multiplier = 1.3
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_indicator.material_override = _cone_mat
	_cone_indicator.visible = false
	_telegraph_root.add_child(_cone_indicator)

	_aim_line = MeshInstance3D.new()
	var abox := BoxMesh.new()
	abox.size = Vector3(0.12, 0.03, 1.0)
	_aim_line.mesh = abox
	_aim_line_mat = StandardMaterial3D.new()
	_aim_line_mat.albedo_color = Color(1.0, 0.46, 0.16, 0.40)
	_aim_line_mat.emission_enabled = true
	_aim_line_mat.emission = Color(1.0, 0.42, 0.14)
	_aim_line_mat.emission_energy_multiplier = 1.8
	_aim_line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aim_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_line.material_override = _aim_line_mat
	_aim_line.visible = false
	_telegraph_root.add_child(_aim_line)


func _ensure_slow_ring() -> void:
	if _slow_ring != null:
		return
	_slow_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	var r: float = 1.35 if is_boss else 0.78
	torus.inner_radius = r - 0.12
	torus.outer_radius = r
	torus.rings = 24
	_slow_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.86, 1.0, 0.78)
	mat.emission_enabled = true
	mat.emission = Color(0.24, 0.82, 1.0)
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slow_ring.material_override = mat
	_slow_ring.position = Vector3(0.0, -0.92 if not is_boss else -1.42, 0.0)
	add_child(_slow_ring)


func _build_interrupt_label() -> void:
	_interrupt_label = Label3D.new()
	_interrupt_label.position = Vector3(0.0, 2.75 if is_boss else 2.35, 0.0)
	_interrupt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_interrupt_label.no_depth_test = true
	_interrupt_label.font_size = 38
	_interrupt_label.pixel_size = 0.007
	_interrupt_label.modulate = Color(1.0, 0.90, 0.25)
	_interrupt_label.outline_size = 9
	_interrupt_label.text = "INTERRUPT!"
	_interrupt_label.visible = false
	add_child(_interrupt_label)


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
		var pct: float = clampf(float(current_hp) / float(maxi(1, max_hp)), 0.02, 1.0)
		_hp_fill.scale.x = pct
	var ready_td := can_be_taken_down()
	if _prompt_label:
		_prompt_label.visible = ready_td
	if _takedown_ring:
		_takedown_ring.visible = ready_td
