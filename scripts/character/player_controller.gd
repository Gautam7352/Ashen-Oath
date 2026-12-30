extends CharacterBody3D

## Full Shadowborn-feel ARPG Player Controller driving an articulated 3D HeroRig:
## - 3-hit melee combo chain (combo_1 -> combo_2 -> leaping combo_3, directional cleave!)
## - Hold-to-Charge Heavy Spin Cleave (real Shadowborn mechanic + radial charge signal!)
## - Dash-roll tumble with generous 0.42s i-frames + afterimage + Frost-Step chill
## - 140ms input buffer, attack-recovery dash cancel, Dual-Stick / Arcade / PC input adapter
## - Basic ranged attacks (Crossbow/Wand/Staff & caster bolts with soft lock-on when aim_assist)
## - Dynamic Takedown Finisher with 0.42s i-frames + hitstop + camera zoom punch + shockwave!

signal hud_updated(state: Dictionary)
signal combat_log(message: String)
signal interacted_prop(prop: Node)
signal player_died()
signal spawn_floating_text(world_pos: Vector3, text: String, color: Color, is_big: bool)
signal impact_feel(shake: float, hitstop_sec: float, zoom: float)
signal play_sfx(sfx_name: String)
signal combo_changed(count: int)
signal summon_thrall_requested(pos: Vector3)
signal charge_progress(ratio: float)

const DamagePipelineScript := preload("res://scripts/combat/damage_pipeline.gd")
const StatsComponentScript := preload("res://scripts/character/stats_component.gd")
const MultiClassScript := preload("res://scripts/character/multi_class_manager.gd")
const LootSystemScript := preload("res://scripts/loot/loot_system.gd")
const HeroRigScript := preload("res://scripts/visuals/hero_rig.gd")
const SlashVFXScript := preload("res://scripts/visuals/slash_vfx.gd")
const InputAdapterScript := preload("res://scripts/character/input_adapter.gd")
const ProjectileScript := preload("res://scripts/combat/projectile.gd")
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")

const INPUT_BUFFER_TTL: float = 0.14
const ATTACK_ACTIVE_WINDOW: float = 0.08
const CHARGE_WINDUP_THRESHOLD: float = 0.15
const CHARGE_READY_THRESHOLD: float = 0.42
const TAKEDOWN_IFRAME_DURATION: float = 0.42
const COMBO_CLEAVE_MAX_TARGETS: int = 3
const SOFT_LOCK_CONE_MOUSE_DEG: float = 28.0
const SOFT_LOCK_CONE_KB_DEG: float = 35.0
const MOUSE_AIM_ACTIVE_MSEC: int = 1500
const FROST_STEP_RADIUS: float = 4.2
const FROST_STEP_SLOW_MULT: float = 0.50
const FROST_STEP_SLOW_DURATION: float = 2.5
const CASTER_BASIC_COOLDOWN: float = 0.38
const CASTER_BASIC_SPEED: float = 20.0
const CASTER_BASIC_RANGE: float = 11.5
const CASTER_CLASSES: Array[String] = ["voidweaver", "pyromancer"]
const SKILL_KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4]
const PROJECTILE_SKILLS: Dictionary = {
	"frost_lance": {"count": 1, "spread_deg": 0.0, "speed": 20.0, "homing": 42.0},
	"dagger_fan": {"count": 5, "spread_deg": 26.0, "speed": 17.5, "homing": 24.0},
	"rift_pulse": {"count": 1, "spread_deg": 0.0, "speed": 19.0, "homing": 48.0},
}

@export var move_speed: float = 8.4
@export var dodge_speed: float = 18.0
@export var dodge_duration: float = 0.28
@export var dodge_iframe_duration: float = 0.42
@export var dodge_cooldown: float = 0.48
@export var attack_range: float = 3.6
@export var attack_cooldown: float = 0.26
@export var aim_assist: bool = true

var stats
var multiclass
var loot
var hero_rig
var input_adapter
var origin_class: String = "vanguard"

var level: int = 1
var xp: int = 0
var xp_needed: int = 100
var max_hp: int = 160
var current_hp: int = 160
var max_mana: int = 80
var current_mana: int = 80
var max_potions: int = 3
var potion_charges: float = 3.0
var potion_refill_mult: float = 1.0
var is_dead: bool = false
var input_blocked: bool = false
var last_attacker_name: String = "The Dark"

var weapons: Array[Dictionary] = [
	{"name": "Iron Longsword", "damage_type": "physical", "base_damage": 40.0, "stagger": 24.0, "life_drain_pct": 0.0, "model_key": "sword_1handed", "weapon_category": "melee_1h"},
	{"name": "Phantom Fang", "damage_type": "ethereal", "base_damage": 38.0, "stagger": 20.0, "life_drain_pct": 6.0, "model_key": "dagger", "weapon_category": "melee_1h"},
]
var active_weapon_idx: int = 0
var skill_cooldowns: Dictionary = {}

var heirloom_bonus_dmg: float = 0.0
var shatter_bonus_dmg: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _hit_combo_count: int = 0
var _hit_combo_timer: float = 0.0
var _charge_time: float = 0.0
var _is_charging: bool = false
var _charge_windup_shown: bool = false
var _charge_ready_notified: bool = false
var _afterimage_timer: float = 0.0
var _footstep_timer: float = 0.0

var _is_dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_cd_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _attack_cd_timer: float = 0.0
var _attack_active_timer: float = 0.0
var _takedown_timer: float = 0.0
var _iframe_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _invulnerable: bool = false

var _buffered_attack_timer: float = 0.0
var _buffered_dodge_timer: float = 0.0
var _buffered_skill_slot: int = -1
var _buffered_skill_timer: float = 0.0
var _buffered_interact_timer: float = 0.0
var _buffered_inputs_fired: int = 0
var _prev_skill_keys: Array[bool] = [false, false, false, false]
var _prev_attack_key_j: bool = false
var _last_mouse_move_msec: int = -10000

var _takedown_target: Node3D = null
var _interact_target: Node = null
var _soft_lock_target: Node3D = null
var _lock_reticle: MeshInstance3D = null
var _potion_regen_accum: float = 0.0
var _mana_regen_accum: float = 0.0
var _hud_tick: float = 0.0


func _ready() -> void:
	add_to_group("player")
	stats = StatsComponentScript.new()
	multiclass = MultiClassScript.new()
	loot = LootSystemScript.new()
	loot.create_starter_items()
	input_adapter = InputAdapterScript.new()

	hero_rig = HeroRigScript.new()
	hero_rig.archetype = origin_class
	hero_rig.position = Vector3(0, -1.0, 0)
	add_child(hero_rig)

	_lock_reticle = FXFactoryScript.make_ground_ring(0.95, Color(1.0, 0.82, 0.34, 0.55))
	_lock_reticle.top_level = true
	_lock_reticle.visible = false
	add_child(_lock_reticle)

	sync_equipped_weapons()
	recompute_stats(true)
	_emit_hud()


func _exit_tree() -> void:
	_takedown_target = null
	_interact_target = null
	_soft_lock_target = null
	_lock_reticle = null
	skill_cooldowns.clear()
	SlashVFXScript.clear_caches()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if input_adapter != null and input_adapter.mode != "pc":
			return
		_last_mouse_move_msec = Time.get_ticks_msec()


func sync_equipped_weapons() -> void:
	if loot:
		weapons = [loot.get_weapon_slot(0), loot.get_weapon_slot(1)]
		if "active_weapon_slot" in loot:
			loot.active_weapon_slot = active_weapon_idx
	active_weapon_idx = clampi(active_weapon_idx, 0, weapons.size() - 1)
	var w: Dictionary = weapons[active_weapon_idx]
	if hero_rig:
		var oh_key := ""
		if loot and loot.equipped_armor.has("offhand"):
			oh_key = String(loot.equipped_armor["offhand"].get("model_key", ""))
		if hero_rig.has_method("set_equipment_visuals"):
			hero_rig.set_equipment_visuals(String(w.get("model_key", "sword_1handed")), String(w.get("damage_type", "physical")), oh_key)
		else:
			hero_rig.set_weapon_visual(String(w.get("damage_type", "physical")))


func preview_origin_class(arch: String) -> void:
	origin_class = arch
	if hero_rig:
		hero_rig.build_archetype(arch)
		sync_equipped_weapons()


func set_origin_class(arch: String) -> void:
	origin_class = arch
	if hero_rig:
		hero_rig.build_archetype(arch)
	if multiclass:
		multiclass.reset_for_class(arch)
	sync_equipped_weapons()
	recompute_stats(true)


func reset_hit_combo() -> void:
	_hit_combo_count = 0
	_hit_combo_timer = 0.0
	combo_changed.emit(0)


func apply_hitstop(duration: float) -> void:
	if duration > 0.0:
		_hitstop_timer = maxf(_hitstop_timer, duration)


func get_equipped_weapon_slot() -> int:
	return active_weapon_idx


func set_weapon_data(slot_idx: int, item: Dictionary) -> void:
	if slot_idx < 0 or slot_idx >= weapons.size() or item.is_empty():
		return
	var entry: Dictionary = item.duplicate(true)
	entry["name"] = String(entry.get("name", weapons[slot_idx].get("name", "Blade")))
	entry["damage_type"] = String(entry.get("damage_type", "physical"))
	entry["base_damage"] = float(entry.get("base_damage", 32.0))
	entry["stagger"] = float(entry.get("stagger", 22.0))
	entry["life_drain_pct"] = float(entry.get("life_drain_pct", 0.0))
	if not entry.has("model_key"):
		entry["model_key"] = "sword_1handed"
	if not entry.has("weapon_category"):
		entry["weapon_category"] = "melee_1h"
	weapons[slot_idx] = entry
	if loot:
		var slot_key := "weapon_a" if slot_idx == 0 else "weapon_b"
		loot.equipped_armor[slot_key] = entry.duplicate(true)
		if "equipped_weapons" in loot and slot_idx < loot.equipped_weapons.size():
			loot.equipped_weapons[slot_idx] = loot.equipped_armor[slot_key]
	if slot_idx == active_weapon_idx:
		sync_equipped_weapons()
		var col := Color(0.72, 0.40, 1.0) if entry["damage_type"] == "ethereal" else Color(1.0, 0.85, 0.35)
		SlashVFXScript.spawn_burst(_get_vfx_parent(), global_position, col, 6, 2.2)
	recompute_stats(false)


func recompute_stats(refill_vitals: bool = false) -> void:
	stats.set_base("max_hp", 145.0 + float(level - 1) * 20.0)
	stats.set_base("max_mana", 80.0 + float(level - 1) * 8.0)
	stats.set_base("might", 12.0 + float(level - 1) * 3.0)
	stats.set_base("crit_chance", 0.20)
	stats.set_base("life_drain_pct", 0.0)
	stats.set_base("damage_pct", 0.0)
	multiclass.apply_passives_to_stats(stats)
	loot.apply_gear_to_stats(stats)

	max_hp = maxi(50, int(round(stats.get_stat("max_hp"))))
	max_mana = maxi(30, int(round(stats.get_stat("max_mana"))))
	if refill_vitals:
		current_hp = max_hp
		current_mana = max_mana
	else:
		current_hp = mini(current_hp, max_hp)
		current_mana = mini(current_mana, max_mana)
	sync_equipped_weapons()
	_emit_hud()


func _is_attack_held() -> bool:
	if input_adapter != null and input_adapter.touch_attack_held:
		return true
	if input_adapter != null and input_adapter.mode != "pc":
		return Input.is_key_pressed(KEY_J)
	return Input.is_action_pressed("attack")


func _capture_buffered_inputs() -> void:
	if Input.is_action_just_pressed("dodge"):
		_buffered_dodge_timer = INPUT_BUFFER_TTL
	var key_j_pressed: bool = Input.is_key_pressed(KEY_J)
	if input_adapter != null and input_adapter.mode != "pc":
		if key_j_pressed and not _prev_attack_key_j:
			_buffered_attack_timer = INPUT_BUFFER_TTL
	elif Input.is_action_just_pressed("attack"):
		_buffered_attack_timer = INPUT_BUFFER_TTL
	_prev_attack_key_j = key_j_pressed
	if Input.is_action_just_pressed("interact"):
		_buffered_interact_timer = INPUT_BUFFER_TTL
	for i in range(SKILL_KEYS.size()):
		var pressed: bool = Input.is_key_pressed(SKILL_KEYS[i])
		var action_name := "skill_%d" % (i + 1)
		var action_just: bool = InputMap.has_action(action_name) and Input.is_action_just_pressed(action_name)
		if (pressed and not _prev_skill_keys[i]) or action_just:
			_buffered_skill_slot = i
			_buffered_skill_timer = INPUT_BUFFER_TTL
		_prev_skill_keys[i] = pressed


func _clear_input_buffers() -> void:
	_buffered_attack_timer = 0.0
	_buffered_dodge_timer = 0.0
	_buffered_skill_slot = -1
	_buffered_skill_timer = 0.0
	_buffered_interact_timer = 0.0
	_prev_attack_key_j = false
	for i in range(_prev_skill_keys.size()):
		_prev_skill_keys[i] = false


func _get_vfx_parent() -> Node:
	var scene := get_tree().current_scene if get_tree() else null
	if scene != null and scene.has_method("get_zone_root") and scene.get("current_zone") != null:
		var zr: Node = scene.get_zone_root(String(scene.get("current_zone")))
		if zr != null and is_instance_valid(zr) and zr.is_inside_tree():
			return zr
	var p := get_parent()
	if p != null and is_instance_valid(p) and p.is_inside_tree():
		return p
	return self


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not input_blocked:
		_capture_buffered_inputs()

	input_adapter.tick(delta)

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		velocity = Vector3.ZERO
		return

	_dodge_cd_timer = maxf(0.0, _dodge_cd_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_attack_active_timer = maxf(0.0, _attack_active_timer - delta)
	_takedown_timer = maxf(0.0, _takedown_timer - delta)
	_iframe_timer = maxf(0.0, _iframe_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_step = 0

	_buffered_attack_timer = maxf(0.0, _buffered_attack_timer - delta)
	_buffered_dodge_timer = maxf(0.0, _buffered_dodge_timer - delta)
	_buffered_interact_timer = maxf(0.0, _buffered_interact_timer - delta)
	if _buffered_skill_timer > 0.0:
		_buffered_skill_timer = maxf(0.0, _buffered_skill_timer - delta)
		if _buffered_skill_timer <= 0.0:
			_buffered_skill_slot = -1

	if _hit_combo_timer > 0.0:
		_hit_combo_timer -= delta
		if _hit_combo_timer <= 0.0:
			_hit_combo_count = 0
			combo_changed.emit(0)

	for k in skill_cooldowns.keys():
		if float(skill_cooldowns[k]) > 0.0:
			skill_cooldowns[k] = maxf(0.0, float(skill_cooldowns[k]) - delta)

	_mana_regen_accum += delta * 9.0
	if _mana_regen_accum >= 1.0:
		var g := int(_mana_regen_accum)
		_mana_regen_accum -= float(g)
		if current_mana < max_mana:
			current_mana = mini(max_mana, current_mana + g)

	if potion_charges < float(max_potions):
		_potion_regen_accum += (delta / 42.0) * potion_refill_mult
		if _potion_regen_accum >= 0.05:
			potion_charges = minf(float(max_potions), potion_charges + _potion_regen_accum)
			_potion_regen_accum = 0.0

	_hud_tick += delta
	if _hud_tick >= 0.14:
		_hud_tick = 0.0
		_emit_hud()

	if input_blocked:
		_clear_input_buffers()
		_is_charging = false
		_charge_windup_shown = false
		_charge_ready_notified = false
		velocity = Vector3.ZERO
		move_and_slide()
		if hero_rig:
			hero_rig.set_move_ratio(0.0)
		if _lock_reticle:
			_lock_reticle.visible = false
		return

	if _is_dodging:
		_dodge_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0 and hero_rig and hero_rig.has_method("spawn_afterimage"):
			_afterimage_timer = 0.07
			hero_rig.spawn_afterimage(_get_vfx_parent())
		velocity = _dodge_dir * dodge_speed
		if _dodge_timer <= 0.0:
			_is_dodging = false
	else:
		var move_dir: Vector3 = input_adapter.get_iso_move_dir()
		var mr := 0.0
		if move_dir.length_squared() > 0.001:
			mr = 1.0
			if not input_adapter.is_dual_stick_firing():
				rotation.y = lerp_angle(rotation.y, atan2(move_dir.x, move_dir.z), 14.0 * delta)
			_footstep_timer -= delta
			if _footstep_timer <= 0.0:
				_footstep_timer = 0.28
				SlashVFXScript.spawn_burst(_get_vfx_parent(), global_position + Vector3(0, -0.82, 0), Color(0.68, 0.64, 0.56), 2, 1.1)
		velocity = move_dir * move_speed * (0.45 if _is_charging else 1.0)
		if hero_rig:
			hero_rig.set_move_ratio(mr)

	_invulnerable = _is_dodging or _iframe_timer > 0.0

	move_and_slide()
	_refresh_contextual_targets()

	if Input.is_action_just_pressed("swap_weapon"):
		swap_weapon()
	if Input.is_action_just_pressed("potion"):
		use_potion()

	# Priority 1: Dodge (cancels attack recovery frames & charge windup, respects active hit frame).
	if _buffered_dodge_timer > 0.0 and _can_start_dodge_now():
		_buffered_dodge_timer = 0.0
		_buffered_inputs_fired += 1
		_start_dodge()

	# Priority 2: Contextual interact / Takedown finisher.
	if _buffered_interact_timer > 0.0 and not _is_dodging and _takedown_timer <= 0.0:
		_buffered_interact_timer = 0.0
		_buffered_inputs_fired += 1
		trigger_contextual_action()

	# Priority 3: Edge-triggered buffered skill cast.
	if _buffered_skill_timer > 0.0 and _buffered_skill_slot >= 0 and not _is_dodging and _takedown_timer <= 0.0 and _attack_active_timer <= 0.0:
		var slot_to_cast: int = _buffered_skill_slot
		_buffered_skill_slot = -1
		_buffered_skill_timer = 0.0
		_buffered_inputs_fired += 1
		cast_active_slot(slot_to_cast)

	# Dual-Stick continuous manual aim & fire (zero target lock-on!)
	if input_adapter.is_dual_stick_firing():
		var aim_dir: Vector3 = input_adapter.get_dual_stick_aim_dir()
		if aim_dir.length_squared() > 0.001:
			rotation.y = lerp_angle(rotation.y, atan2(aim_dir.x, aim_dir.z), 20.0 * delta)
		if _attack_cd_timer <= 0.0 and not _is_dodging and _takedown_timer <= 0.0:
			perform_attack()
		return

	# Priority 4: Instant tap-attack + hold-to-charge spin cleave (zero release latency!)
	if _buffered_attack_timer > 0.0 and not _is_dodging and _takedown_timer <= 0.0 and _attack_cd_timer <= 0.0:
		_buffered_attack_timer = 0.0
		_buffered_inputs_fired += 1
		if input_adapter.mode == "arcade":
			_apply_arcade_soft_cone()
		else:
			_aim_toward_cursor_or_lock(attack_range + 4.5)
		perform_attack()
		if _is_attack_held():
			_is_charging = true
			_charge_time = 0.0
			_charge_windup_shown = false
			_charge_ready_notified = false

	if _is_charging:
		if _is_attack_held() and not _is_dodging and _takedown_timer <= 0.0:
			_charge_time += delta
			charge_progress.emit(clampf(_charge_time / CHARGE_READY_THRESHOLD, 0.0, 1.0))
			if _charge_time >= CHARGE_WINDUP_THRESHOLD and not _charge_windup_shown:
				_charge_windup_shown = true
				if hero_rig:
					hero_rig.play_action("charge", 0.35)
				SlashVFXScript.spawn_burst(_get_vfx_parent(), global_position, Color(1.0, 0.86, 0.38), 5, 2.0)
			if _charge_time >= CHARGE_READY_THRESHOLD and not _charge_ready_notified:
				_charge_ready_notified = true
				SlashVFXScript.spawn_slash_arc(_get_vfx_parent(), global_position, rotation.y, Color(1.0, 0.85, 0.28), 2.1, false)
		else:
			var charged_ready: bool = _charge_time >= CHARGE_READY_THRESHOLD
			_is_charging = false
			_charge_windup_shown = false
			_charge_ready_notified = false
			charge_progress.emit(0.0)
			if charged_ready and not _is_dodging and _takedown_timer <= 0.0:
				_perform_charged_spin()


func begin_touch_attack() -> void:
	input_adapter.touch_attack_held = true
	_buffered_attack_timer = INPUT_BUFFER_TTL


func release_touch_attack() -> void:
	input_adapter.touch_attack_held = false
	if _is_charging:
		release_charge_attack()


func release_charge_attack() -> void:
	var charged_ready: bool = _charge_time >= CHARGE_READY_THRESHOLD
	_is_charging = false
	_charge_windup_shown = false
	_charge_ready_notified = false
	charge_progress.emit(0.0)
	if charged_ready and not _is_dodging and _takedown_timer <= 0.0:
		_perform_charged_spin()


func _apply_arcade_soft_cone() -> void:
	var cands: Array[Vector3] = []
	var nodes: Array[Node3D] = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead or not e.is_visible_in_tree():
			continue
		cands.append(e.global_position)
		nodes.append(e)
	var idx: int = InputAdapterScript.pick_arcade_cone_target_index(global_position, rotation.y, cands, 5.8, 30.0)
	if idx >= 0:
		var to_e := nodes[idx].global_position - global_position
		to_e.y = 0.0
		if to_e.length_squared() > 0.05:
			rotation.y = atan2(to_e.x, to_e.z)


func trigger_contextual_action() -> void:
	if _takedown_target != null:
		_perform_takedown(_takedown_target)
	elif _interact_target != null:
		interacted_prop.emit(_interact_target)


func _can_start_dodge_now() -> bool:
	return not is_dead and not input_blocked and not _is_dodging and _dodge_cd_timer <= 0.0 and _attack_active_timer <= 0.0 and _takedown_timer <= 0.0


func try_dodge() -> bool:
	if is_dead or input_blocked:
		return false
	if _can_start_dodge_now():
		_start_dodge()
		return true
	_buffered_dodge_timer = INPUT_BUFFER_TTL
	return false


func _start_dodge() -> void:
	if _attack_cd_timer > 0.0 and _attack_active_timer <= 0.0:
		_attack_cd_timer = 0.0
	_is_dodging = true
	_iframe_timer = maxf(_iframe_timer, dodge_iframe_duration)
	_invulnerable = true
	_dodge_timer = dodge_duration
	_dodge_cd_timer = dodge_cooldown
	_is_charging = false
	_charge_windup_shown = false
	_charge_ready_notified = false
	_afterimage_timer = 0.02
	charge_progress.emit(0.0)
	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
	_dodge_dir = flat_vel.normalized() if flat_vel.length_squared() > 0.05 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if hero_rig:
		hero_rig.play_action("dodge", dodge_duration)
	play_sfx.emit("dodge")
	var vfx_parent := _get_vfx_parent()
	SlashVFXScript.spawn_burst(vfx_parent, global_position + Vector3(0, -0.5, 0), Color(0.75, 0.78, 0.90), 5, 2.2)

	if loot and loot.has_affix("frost_step"):
		_trigger_frost_step(vfx_parent)


func _trigger_frost_step(vfx_parent: Node) -> void:
	SlashVFXScript.spawn_slash_arc(vfx_parent, global_position, 0.0, Color(0.42, 0.88, 1.0), FROST_STEP_RADIUS, true)
	SlashVFXScript.spawn_burst(vfx_parent, global_position, Color(0.55, 0.92, 1.0), 10, 3.8)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_dead or not enemy.is_visible_in_tree():
			continue
		if global_position.distance_to(enemy.global_position) <= FROST_STEP_RADIUS:
			if enemy.has_method("apply_slow"):
				enemy.apply_slow(FROST_STEP_SLOW_MULT, FROST_STEP_SLOW_DURATION)
			elif enemy.has_method("apply_chill"):
				enemy.apply_chill(FROST_STEP_SLOW_DURATION, FROST_STEP_SLOW_MULT)
			elif enemy.has_method("_enter_stun"):
				enemy._enter_stun(0.35)
			spawn_floating_text.emit(enemy.global_position + Vector3(0, 2.0, 0), "CHILL", Color(0.48, 0.90, 1.0), false)
	combat_log.emit("Frost-Step chilled nearby foes!")


func swap_weapon() -> void:
	active_weapon_idx = (active_weapon_idx + 1) % weapons.size()
	sync_equipped_weapons()
	var w: Dictionary = weapons[active_weapon_idx]
	var col := Color(0.72, 0.40, 1.0) if w["damage_type"] == "ethereal" else Color(1.0, 0.86, 0.42)
	SlashVFXScript.spawn_burst(_get_vfx_parent(), global_position + Vector3(0, 0.4, 0), col, 5, 2.0)
	play_sfx.emit("ethereal_slash" if w["damage_type"] == "ethereal" else "swing_1")
	combat_log.emit("Swapped to %s [%s]" % [w["name"], w["damage_type"].to_upper()])
	_emit_hud()


func use_potion() -> void:
	if potion_charges < 1.0 or current_hp >= max_hp:
		return
	potion_charges -= 1.0
	var heal := int(max_hp * 0.45)
	current_hp = mini(max_hp, current_hp + heal)
	play_sfx.emit("potion")
	spawn_floating_text.emit(global_position + Vector3(0, 1.8, 0), "+%d HP" % heal, Color(0.35, 0.95, 0.48), false)
	SlashVFXScript.spawn_burst(_get_vfx_parent(), global_position, Color(0.35, 0.95, 0.48), 8, 2.6)
	_emit_hud()


func _effective_weapon_dmg(weapon: Dictionary) -> float:
	var b := float(weapon.get("base_damage", 40.0)) + heirloom_bonus_dmg
	if String(weapon.get("damage_type", "physical")) == "psychic":
		b += shatter_bonus_dmg
	return b


func _is_ranged_basic_attack(weapon: Dictionary) -> bool:
	if bool(weapon.get("is_ranged", false)):
		return true
	var w_cat := String(weapon.get("weapon_category", ""))
	if w_cat in ["crossbow", "wand", "staff"]:
		return true
	if origin_class in CASTER_CLASSES:
		return true
	var w_name: String = String(weapon.get("name", "")).to_lower()
	for kw in ["staff", "orb", "wand", "tome", "scepter", "rod", "crossbow", "arbalest"]:
		if w_name.find(kw) >= 0:
			return true
	return false


func _perform_ranged_basic_attack(weapon: Dictionary) -> void:
	var atk_spd: float = 1.0 + (float(stats.get_attack_speed_bonus()) if stats and stats.has_method("get_attack_speed_bonus") else 0.0)
	_attack_cd_timer = CASTER_BASIC_COOLDOWN / atk_spd
	_attack_active_timer = ATTACK_ACTIVE_WINDOW
	_combo_reset_timer = 0.95
	_combo_step = (_combo_step % 3) + 1

	var dual_stick: bool = input_adapter != null and bool(input_adapter.is_dual_stick_firing())
	var locked_target: Node3D = null if dual_stick else _aim_toward_cursor_or_lock(CASTER_BASIC_RANGE)
	var d_type: String = String(weapon.get("damage_type", "ethereal"))
	var w_cat: String = String(weapon.get("weapon_category", ""))
	var bolt_col := Color(0.70, 0.38, 1.0)
	if d_type == "fire":
		bolt_col = Color(1.0, 0.48, 0.14)
	elif d_type == "psychic":
		bolt_col = Color(1.0, 0.35, 0.85)
	elif d_type == "physical":
		bolt_col = Color(0.95, 0.85, 0.55) if w_cat == "crossbow" else Color(0.45, 0.82, 1.0)

	var vfx_parent := _get_vfx_parent()
	if hero_rig:
		hero_rig.play_action("skill" if w_cat != "crossbow" else "combo_1", 0.24)
	SlashVFXScript.spawn_burst(vfx_parent, global_position + Vector3(0, 0.8, 0), bolt_col, 4, 1.8)
	play_sfx.emit("ethereal_slash" if d_type in ["ethereal", "psychic"] else "swing_%d" % _combo_step)

	var base_w_dmg: float = _effective_weapon_dmg(weapon)
	_smash_nearby_breakables(attack_range)
	_ignite_nearby_braziers(attack_range)
	_hit_training_dummies(CASTER_BASIC_RANGE, int(round(base_w_dmg)))

	var spell_bonus: float = float(stats.get_spell_power_bonus()) if stats and stats.has_method("get_spell_power_bonus") else 0.0
	var dmg_pct: float = float(stats.get_damage_pct()) if stats and stats.has_method("get_damage_pct") else 0.0
	var might_bonus: float = float(stats.get_stat("might")) * 0.025 + spell_bonus
	var ratio: float = 1.15 if _combo_step == 3 else 1.0
	var raw_proj_dmg: int = maxi(1, int(round(base_w_dmg * ratio * (1.0 + might_bonus) * (1.0 + dmg_pct))))

	var dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var proj := Area3D.new()
	proj.set_script(ProjectileScript)
	proj.position = global_position + Vector3(dir.x * 0.75, 0.9, dir.z * 0.75)
	vfx_parent.add_child(proj)
	proj.setup(
		dir,
		CASTER_BASIC_SPEED,
		raw_proj_dmg,
		false,
		String(weapon.get("name", "Arcane Bolt")),
		bolt_col,
		locked_target,
		float(weapon.get("stagger", 16.0)),
		42.0 if (aim_assist and not dual_stick) else 0.0
	)


func perform_attack() -> void:
	var weapon: Dictionary = weapons[active_weapon_idx]
	if _is_ranged_basic_attack(weapon):
		_perform_ranged_basic_attack(weapon)
		return

	var atk_spd: float = 1.0 + (float(stats.get_attack_speed_bonus()) if stats and stats.has_method("get_attack_speed_bonus") else 0.0)
	_attack_cd_timer = attack_cooldown / atk_spd
	_attack_active_timer = ATTACK_ACTIVE_WINDOW
	_combo_reset_timer = 0.95
	_combo_step = (_combo_step % 3) + 1
	var dmg_type := String(weapon.get("damage_type", "physical"))
	var is_finisher := (_combo_step == 3)
	var ratio := 1.45 if is_finisher else (1.12 if _combo_step == 2 else 1.0)
	var stag_mult := 1.5 if is_finisher else 1.0
	var w_base := _effective_weapon_dmg(weapon)
	var w_stag := float(weapon.get("stagger", 24.0))
	var w_drain := float(weapon.get("life_drain_pct", 0.0))

	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	move_and_collide(fwd * (0.75 if is_finisher else 0.35))

	if hero_rig:
		hero_rig.play_action("combo_%d" % _combo_step, 0.28 if not is_finisher else 0.36)
	var arc_col := Color(0.70, 0.38, 1.0) if dmg_type == "ethereal" else (Color(1.0, 0.35, 0.82) if dmg_type == "psychic" else (Color(1.0, 0.78, 0.28) if is_finisher else Color(0.98, 0.94, 0.80)))
	SlashVFXScript.spawn_slash_arc(_get_vfx_parent(), global_position, rotation.y, arc_col, attack_range * (1.0 if is_finisher else 0.78), is_finisher)
	play_sfx.emit("ethereal_slash" if dmg_type == "ethereal" else ("swing_heavy" if is_finisher else "swing_%d" % _combo_step))

	_smash_nearby_breakables(attack_range)
	_ignite_nearby_braziers(attack_range)
	_hit_training_dummies(attack_range, int(round(w_base * ratio)))

	var reach := attack_range * (1.15 if is_finisher else 1.0)
	var candidates: Array[Dictionary] = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_dead or not enemy.is_visible_in_tree():
			continue
		var dist := global_position.distance_to(enemy.global_position)
		if dist <= reach:
			var to_e: Vector3 = enemy.global_position - global_position
			to_e.y = 0.0
			if to_e.length() >= 1.8 and fwd.dot(to_e.normalized()) < -0.10:
				continue
			candidates.append({"node": enemy, "dist": dist})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	var max_hits: int = candidates.size() if is_finisher else mini(COMBO_CLEAVE_MAX_TARGETS, candidates.size())
	var hit_any := false
	for idx in range(max_hits):
		var target_enemy: Node3D = candidates[idx]["node"]
		_deal_hit_to_enemy(target_enemy, w_base, ratio, dmg_type, w_stag * stag_mult, w_drain)
		if is_finisher and target_enemy.has_method("apply_hitstop"):
			target_enemy.apply_hitstop(0.045)
		hit_any = true
	if hit_any and is_finisher:
		apply_hitstop(0.045)
		impact_feel.emit(0.32, 0.045, 0.06)


func _perform_charged_spin() -> void:
	_attack_cd_timer = 0.42
	_attack_active_timer = ATTACK_ACTIVE_WINDOW
	var weapon: Dictionary = weapons[active_weapon_idx]
	var w_base := _effective_weapon_dmg(weapon)
	var dmg_type := String(weapon.get("damage_type", "physical"))
	if hero_rig:
		hero_rig.play_action("spin_cleave", 0.38)
	var col := Color(0.75, 0.35, 1.0) if dmg_type == "ethereal" else Color(1.0, 0.72, 0.22)
	SlashVFXScript.spawn_slash_arc(_get_vfx_parent(), global_position, rotation.y, col, 4.8, true)
	play_sfx.emit("swing_heavy")
	_smash_nearby_breakables(4.8)
	_ignite_nearby_braziers(4.8)
	_hit_training_dummies(4.8, int(round(w_base * 2.15)))
	var hit_any := false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_dead or not enemy.is_visible_in_tree():
			continue
		if global_position.distance_to(enemy.global_position) <= 4.8:
			_deal_hit_to_enemy(enemy, w_base, 2.15, dmg_type, float(weapon["stagger"]) * 1.8, float(weapon["life_drain_pct"]))
			if enemy.has_method("apply_hitstop"):
				enemy.apply_hitstop(0.08)
			hit_any = true
	if hit_any:
		apply_hitstop(0.08)
	impact_feel.emit(0.45, 0.08, 0.10)
	combat_log.emit("CHARGED SPIN CLEAVE!")


func _spawn_skill_projectiles(skill_id: String, def: Dictionary, base_dmg: float, power_ratio: float, s_color: Color, locked_target: Node3D = null) -> void:
	var cfg: Dictionary = PROJECTILE_SKILLS[skill_id]
	var count: int = int(cfg.get("count", 1))
	var spread_deg: float = float(cfg.get("spread_deg", 0.0))
	var spd: float = float(cfg.get("speed", 19.0))
	var homing_deg: float = float(cfg.get("homing", 42.0)) if aim_assist else 0.0
	var vfx_parent := _get_vfx_parent()

	var spell_bonus: float = float(stats.get_spell_power_bonus()) if stats and stats.has_method("get_spell_power_bonus") else 0.0
	var dmg_pct: float = float(stats.get_damage_pct()) if stats and stats.has_method("get_damage_pct") else 0.0
	var might_bonus: float = float(stats.get_stat("might")) * 0.025 + spell_bonus
	var raw_proj_dmg: int = maxi(1, int(round(base_dmg * power_ratio * (1.0 + might_bonus) * (1.0 + dmg_pct))))
	var stag: float = float(def.get("stagger", 15.0))

	for i in range(count):
		var angle_offset_deg: float = 0.0
		if count > 1:
			var t: float = float(i) / float(count - 1)
			angle_offset_deg = lerpf(-spread_deg, spread_deg, t)
		var yaw := rotation.y + deg_to_rad(angle_offset_deg)
		var dir := Vector3(sin(yaw), 0.0, cos(yaw))
		var proj := Area3D.new()
		proj.set_script(ProjectileScript)
		proj.position = global_position + Vector3(dir.x * 0.75, 0.9, dir.z * 0.75)
		vfx_parent.add_child(proj)
		proj.setup(dir, spd, raw_proj_dmg, false, String(def.get("name", skill_id)), s_color, locked_target, stag, homing_deg)


func cast_active_slot(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= multiclass.active_bar.size():
		return
	var skill_id: String = multiclass.active_bar[slot_idx]
	if skill_id == "" or float(skill_cooldowns.get(skill_id, 0.0)) > 0.0:
		return
	var def: Dictionary = multiclass.get_skill_def(skill_id)
	if def.is_empty():
		return
	var cost: int = int(def.get("mana_cost", 10))
	if current_mana < cost:
		combat_log.emit("Not enough Mana for %s" % def["name"])
		return

	var s_range: float = float(def.get("range", 4.0))
	if skill_id == "soul_siphon":
		s_range = maxf(s_range, 8.5)
	var locked_target := _aim_toward_cursor_or_lock(maxf(s_range, 10.5 if PROJECTILE_SKILLS.has(skill_id) else 8.5))

	current_mana -= cost
	var cdr: float = float(stats.get_cooldown_reduction()) if stats and stats.has_method("get_cooldown_reduction") else 0.0
	skill_cooldowns[skill_id] = maxf(0.4, float(def.get("cooldown", 4.0)) * (1.0 - cdr))
	var rank: int = maxi(1, int(multiclass.invested_ranks.get(skill_id, 1)))
	var rank_bonus: float = 1.0 + float(rank - 1) * 0.18
	var s_color: Color = def.get("color", Color(0.9, 0.7, 0.4))
	var vfx_parent := _get_vfx_parent()

	if float(def.get("dash_distance", 0.0)) > 0.0:
		var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		SlashVFXScript.spawn_burst(vfx_parent, global_position, s_color, 8, 2.8)
		move_and_collide(fwd * float(def["dash_distance"]))

	if int(def.get("heal_self", 0)) > 0:
		var heal: int = int(round(float(def["heal_self"]) * rank_bonus))
		current_hp = mini(max_hp, current_hp + heal)
		spawn_floating_text.emit(global_position + Vector3(0, 1.9, 0), "+%d" % heal, Color(0.4, 1.0, 0.6), false)

	if bool(def.get("summon_thrall", false)):
		summon_thrall_requested.emit(global_position + Vector3(1.8, 0, 0.8))

	if hero_rig:
		hero_rig.play_action("skill", 0.34)
	play_sfx.emit("ethereal_slash" if def["damage_type"] in ["ethereal", "psychic"] else "swing_heavy")
	_smash_nearby_breakables(s_range)
	_ignite_nearby_braziers(s_range)
	var weapon: Dictionary = weapons[active_weapon_idx]
	var base_w_dmg: float = _effective_weapon_dmg(weapon)
	var p_ratio: float = float(def["power_ratio"]) * rank_bonus
	_hit_training_dummies(s_range, int(round(base_w_dmg * p_ratio)))

	if PROJECTILE_SKILLS.has(skill_id):
		SlashVFXScript.spawn_burst(vfx_parent, global_position + Vector3(0, 0.8, 0), s_color, 7, 2.4)
		_spawn_skill_projectiles(skill_id, def, base_w_dmg, p_ratio, s_color, locked_target)
		if skill_id == "rift_pulse":
			SlashVFXScript.spawn_slash_arc(vfx_parent, global_position, rotation.y, s_color, 3.8, true)
	elif bool(def.get("is_aoe", false)):
		SlashVFXScript.spawn_slash_arc(vfx_parent, global_position, rotation.y, s_color, s_range * 0.9, true)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy.is_dead or not enemy.is_visible_in_tree():
				continue
			if global_position.distance_to(enemy.global_position) <= s_range:
				_deal_hit_to_enemy(enemy, base_w_dmg, p_ratio, String(def["damage_type"]), float(def["stagger"]), float(weapon["life_drain_pct"]))
				if enemy.has_method("apply_hitstop"):
					enemy.apply_hitstop(0.045)
	else:
		SlashVFXScript.spawn_slash_arc(vfx_parent, global_position, rotation.y, s_color, s_range * 0.9, false)
		var target: Node3D = locked_target if (locked_target != null and global_position.distance_to(locked_target.global_position) <= s_range + 1.0) else _find_nearest_enemy(s_range)
		if target != null:
			_deal_hit_to_enemy(target, base_w_dmg, p_ratio, String(def["damage_type"]), float(def["stagger"]), float(weapon["life_drain_pct"]))
			if target.has_method("apply_hitstop"):
				target.apply_hitstop(0.045)
	impact_feel.emit(0.28, 0.045, 0.05)
	_emit_hud()


func _deal_hit_to_enemy(target: Node3D, base_dmg: float, power_ratio: float, dmg_type: String, stagger_dmg: float, wpn_drain: float) -> void:
	var spell_bonus: float = float(stats.get_spell_power_bonus()) if (dmg_type in ["ethereal", "psychic"] and stats.has_method("get_spell_power_bonus")) else 0.0
	var might_bonus: float = float(stats.get_stat("might")) * 0.025 + spell_bonus
	var dmg_pct: float = float(stats.get_damage_pct()) if stats.has_method("get_damage_pct") else 0.0
	var base_crit: float = float(stats.get_crit_chance_capped()) if stats.has_method("get_crit_chance_capped") else float(stats.get_stat("crit_chance"))
	var crit_chance: float = clampf(base_crit + (0.10 if _hit_combo_count >= 8 else 0.0), 0.0, 0.75)

	_hit_combo_count += 1
	_hit_combo_timer = 3.2
	combo_changed.emit(_hit_combo_count)
	var drain_pct := wpn_drain + float(stats.get_stat("life_drain_pct"))
	if loot and loot.has_affix("vampiric_edge"):
		drain_pct += 6.0
	if loot and loot.has_affix("soul_reaper") and target.is_spectral:
		power_ratio *= 1.20
	if loot and loot.has_affix("executioner") and (float(target.current_hp) / float(maxi(1, target.max_hp))) < 0.30:
		power_ratio *= 1.35
	var is_crit := randf() < crit_chance

	var hit: Dictionary = DamagePipelineScript.calculate_hit(
		base_dmg, 0.0, power_ratio, might_bonus, is_crit, 0.0,
		dmg_type, target.armor, {}, target.is_spectral, drain_pct, dmg_pct
	)
	target.apply_damage(hit["final_damage"], stagger_dmg, global_position, false)
	if loot and loot.has_affix("chain_spark") and randf() < 0.20:
		for other in get_tree().get_nodes_in_group("enemies"):
			if other != target and not other.is_dead and other.is_visible_in_tree() and target.global_position.distance_to(other.global_position) < 6.0:
				other.apply_damage(maxi(1, int(hit["final_damage"] * 0.45)), 8.0, target.global_position, false)
				SlashVFXScript.spawn_slash_arc(_get_vfx_parent(), other.global_position, 0.0, Color(0.42, 0.86, 1.0), 1.8, false)
				break
	if hit["heal_on_hit"] > 0.0:
		current_hp = mini(max_hp, current_hp + int(round(hit["heal_on_hit"])))

	if hit["is_resisted"]:
		play_sfx.emit("hit_resisted")
	elif is_crit:
		play_sfx.emit("hit_crit")
		apply_hitstop(0.06)
		if target.has_method("apply_hitstop"):
			target.apply_hitstop(0.06)
		impact_feel.emit(0.35, 0.06, 0.04)
	else:
		play_sfx.emit("hit_heavy" if power_ratio >= 1.35 else "hit_light")

	var col := Color(1.0, 0.95, 0.85)
	if dmg_type == "ethereal": col = Color(0.68, 0.45, 1.0)
	elif dmg_type == "psychic": col = Color(1.0, 0.35, 0.82)
	if is_crit: col = Color(1.0, 0.85, 0.2)
	elif hit["is_resisted"]: col = Color(0.62, 0.62, 0.68)

	var label_txt := "%d%s" % [hit["final_damage"], "!" if is_crit else ""]
	if hit["is_resisted"]:
		label_txt += " RES"
	spawn_floating_text.emit(target.global_position + Vector3(0, 2.0, 0), label_txt, col, is_crit)


func _perform_takedown(target: Node3D) -> void:
	_takedown_timer = TAKEDOWN_IFRAME_DURATION
	_iframe_timer = maxf(_iframe_timer, TAKEDOWN_IFRAME_DURATION)
	_invulnerable = true
	_is_charging = false
	_charge_windup_shown = false
	_charge_ready_notified = false
	if hero_rig:
		hero_rig.play_action("takedown", TAKEDOWN_IFRAME_DURATION)
	play_sfx.emit("takedown")
	apply_hitstop(0.08)
	if target.has_method("apply_hitstop"):
		target.apply_hitstop(0.08)
	impact_feel.emit(0.75, 0.08, 0.22)
	var dmg: int = int(target.max_hp * 0.45) if target.is_boss else int(target.max_hp)
	SlashVFXScript.spawn_slash_arc(_get_vfx_parent(), target.global_position, rotation.y, Color(1.0, 0.78, 0.22), 4.2, true)
	spawn_floating_text.emit(target.global_position + Vector3(0, 2.3, 0), "TAKEDOWN %d!" % dmg, Color(1.0, 0.84, 0.22), true)
	target.apply_damage(dmg, 0.0, global_position, true)
	var potion_gain: float = 0.50 if (loot and loot.has_affix("sunbell_grace")) else 0.25
	potion_charges = minf(float(max_potions), potion_charges + potion_gain)
	combat_log.emit("DYNAMIC TAKEDOWN on %s! (+%.2f potion)" % [target.enemy_name, potion_gain])
	_emit_hud()


func _smash_nearby_breakables(radius: float) -> void:
	for b in get_tree().get_nodes_in_group("breakables"):
		if is_instance_valid(b) and b.is_visible_in_tree() and not bool(b.get("is_broken")) and global_position.distance_to(b.global_position) <= radius:
			b.smash()


func _ignite_nearby_braziers(radius: float) -> void:
	for br in get_tree().get_nodes_in_group("braziers"):
		if is_instance_valid(br) and br.is_visible_in_tree() and br.can_interact() and global_position.distance_to(br.global_position) <= radius:
			br.light_now(false)


func _hit_training_dummies(radius: float, dmg: int) -> void:
	for d in get_tree().get_nodes_in_group("training_dummies"):
		if is_instance_valid(d) and d.is_visible_in_tree() and global_position.distance_to(d.global_position) <= radius:
			d.take_training_hit(dmg)
			play_sfx.emit("hit_light")
			spawn_floating_text.emit(d.global_position + Vector3(0, 1.8, 0), str(dmg), Color(1.0, 0.92, 0.52), false)


func take_damage(amount: int, attacker_name: String) -> void:
	if is_dead or _invulnerable:
		if _invulnerable:
			spawn_floating_text.emit(global_position + Vector3(0, 1.8, 0), "DODGED", Color(0.65, 0.92, 1.0), false)
		return
	current_hp = maxi(0, current_hp - amount)
	last_attacker_name = attacker_name if attacker_name != "" else "The Dark"
	if hero_rig:
		hero_rig.flash_hit()
	play_sfx.emit("hit_heavy")
	impact_feel.emit(0.38, 0.02, 0.0)
	spawn_floating_text.emit(global_position + Vector3(0, 1.8, 0), "-%d" % amount, Color(1.0, 0.28, 0.32), false)
	combat_log.emit("%s hit you for %d" % [attacker_name, amount])
	if current_hp <= 0:
		is_dead = true
		player_died.emit()
	_emit_hud()


func full_heal() -> void:
	current_hp = max_hp
	current_mana = max_mana
	potion_charges = float(max_potions)
	is_dead = false
	_is_dodging = false
	_is_charging = false
	_charge_windup_shown = false
	_charge_ready_notified = false
	_takedown_timer = 0.0
	_iframe_timer = 0.0
	_attack_active_timer = 0.0
	_hitstop_timer = 0.0
	_invulnerable = false
	_clear_input_buffers()
	_emit_hud()


func grant_xp_and_gold(xp_amt: int, gold_amt: int) -> void:
	xp += xp_amt
	loot.gold += gold_amt
	while xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = DamagePipelineScript.xp_to_next_level(level)
		multiclass.skill_points += 1
		if level % 3 == 0:
			multiclass.oath_shards += 1
		recompute_stats(true)
		play_sfx.emit("levelup")
		SlashVFXScript.spawn_slash_arc(_get_vfx_parent(), global_position, 0.0, Color(1.0, 0.88, 0.28), 4.0, true)
		spawn_floating_text.emit(global_position + Vector3(0, 2.4, 0), "LEVEL %d!" % level, Color(1.0, 0.88, 0.28), true)
		combat_log.emit("LEVEL UP to %d! (+1 Skill Point)" % level)
	_emit_hud()


func _is_mouse_aim_active() -> bool:
	if input_adapter != null and input_adapter.mode != "pc":
		return false
	return (Time.get_ticks_msec() - _last_mouse_move_msec) <= MOUSE_AIM_ACTIVE_MSEC


func _aim_toward_cursor() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var mouse_pos := get_viewport().get_mouse_position()
	var origin := cam.project_ray_origin(mouse_pos)
	var dir := cam.project_ray_normal(mouse_pos)
	if absf(dir.y) > 0.001:
		var t := (global_position.y - origin.y) / dir.y
		if t > 0.0:
			var hit := origin + dir * t
			var to_hit := hit - global_position
			to_hit.y = 0.0
			if to_hit.length_squared() > 0.25:
				rotation.y = atan2(to_hit.x, to_hit.z)


func _find_soft_lock_target(max_dist: float, cone_half_deg: float = SOFT_LOCK_CONE_KB_DEG) -> Node3D:
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var cos_limit := cos(deg_to_rad(cone_half_deg))
	var best: Node3D = null
	var best_score: float = 1e9
	for node in get_tree().get_nodes_in_group("enemies"):
		if node.is_dead or not node.is_visible_in_tree():
			continue
		var to_e: Vector3 = node.global_position - global_position
		to_e.y = 0.0
		var d: float = to_e.length()
		if d > max_dist:
			continue
		if d > 0.05:
			var dir_e: Vector3 = to_e / d
			var dot_val: float = fwd.dot(dir_e)
			if dot_val < cos_limit:
				continue
			var angle_rad: float = acos(clampf(dot_val, -1.0, 1.0))
			var score: float = d + angle_rad * 2.5
			if score < best_score:
				best_score = score
				best = node
		else:
			return node
	if best == null:
		var fallback_dist: float = minf(3.5, max_dist) if _is_mouse_aim_active() else max_dist
		best = _find_nearest_enemy(fallback_dist)
	return best


func _aim_toward_cursor_or_lock(max_dist: float = 9.0) -> Node3D:
	var mouse_active := _is_mouse_aim_active()
	if mouse_active:
		_aim_toward_cursor()
	if not aim_assist:
		return null
	var cone_deg := SOFT_LOCK_CONE_MOUSE_DEG if mouse_active else SOFT_LOCK_CONE_KB_DEG
	var target := _find_soft_lock_target(max_dist, cone_deg)
	if target != null:
		var to_t: Vector3 = target.global_position - global_position
		to_t.y = 0.0
		if to_t.length_squared() > 0.04:
			rotation.y = atan2(to_t.x, to_t.z)
	return target


func _find_nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for node in get_tree().get_nodes_in_group("enemies"):
		if node.is_dead or not node.is_visible_in_tree():
			continue
		var d := global_position.distance_to(node.global_position)
		if d <= best_d:
			best_d = d
			best = node
	return best


func _refresh_contextual_targets() -> void:
	var nearest_enemy := _find_nearest_enemy(attack_range + 0.6)
	var next_td: Node3D = nearest_enemy if (nearest_enemy != null and nearest_enemy.can_be_taken_down()) else null
	var next_int: Node = null
	if next_td == null:
		var best_d := 3.4
		for prop in get_tree().get_nodes_in_group("interactables"):
			if not prop.is_visible_in_tree() or not prop.can_interact():
				continue
			var d := global_position.distance_to(prop.global_position)
			if d <= best_d:
				best_d = d
				next_int = prop

	var lock_candidate: Node3D = _find_soft_lock_target(9.0, SOFT_LOCK_CONE_MOUSE_DEG if _is_mouse_aim_active() else SOFT_LOCK_CONE_KB_DEG) if aim_assist else null
	_soft_lock_target = lock_candidate
	if _lock_reticle:
		if _soft_lock_target != null and is_instance_valid(_soft_lock_target) and not _soft_lock_target.is_dead and _soft_lock_target.is_visible_in_tree():
			_lock_reticle.visible = true
			_lock_reticle.global_position = Vector3(_soft_lock_target.global_position.x, _soft_lock_target.global_position.y - 0.92, _soft_lock_target.global_position.z)
		else:
			_lock_reticle.visible = false

	if next_td != _takedown_target or next_int != _interact_target:
		_takedown_target = next_td
		_interact_target = next_int
		_emit_hud()


func _emit_hud() -> void:
	var w: Dictionary = weapons[active_weapon_idx]
	var prompt := ""
	if _takedown_target != null:
		prompt = "[E] TAKEDOWN: %s" % _takedown_target.enemy_name
	elif _interact_target != null:
		prompt = _interact_target.prompt_text
	hud_updated.emit({
		"hp": current_hp,
		"max_hp": max_hp,
		"mana": current_mana,
		"max_mana": max_mana,
		"level": level,
		"xp": xp,
		"xp_needed": xp_needed,
		"gold": loot.gold if loot else 0,
		"weapon_name": w["name"],
		"weapon_type": w["damage_type"],
		"potions": potion_charges,
		"max_potions": max_potions,
		"prompt": prompt,
		"active_bar": multiclass.active_bar.duplicate() if multiclass else [],
		"cooldowns": skill_cooldowns.duplicate(),
	})


func to_save_dict() -> Dictionary:
	return {
		"origin_class": origin_class,
		"level": level,
		"xp": xp,
		"xp_needed": xp_needed,
		"active_weapon_idx": active_weapon_idx,
		"multiclass": multiclass.to_dict(),
		"loot": loot.to_dict(),
	}


func load_save_dict(data: Dictionary) -> void:
	if data.is_empty():
		return
	origin_class = String(data.get("origin_class", origin_class))
	if hero_rig:
		hero_rig.build_archetype(origin_class)
	level = int(data.get("level", level))
	xp = int(data.get("xp", xp))
	xp_needed = int(data.get("xp_needed", xp_needed))
	active_weapon_idx = int(data.get("active_weapon_idx", active_weapon_idx)) % weapons.size()
	if data.has("multiclass"):
		multiclass.from_dict(data["multiclass"])
	if data.has("loot"):
		loot.from_dict(data["loot"])
		if "active_weapon_slot" in loot:
			loot.active_weapon_slot = active_weapon_idx
	sync_equipped_weapons()
	recompute_stats(true)
