extends CharacterBody3D

## Full Shadowborn-feel ARPG Player Controller driving an articulated 3D HeroRig:
## - 3-hit melee combo chain (combo_1 -> combo_2 -> leaping combo_3!)
## - Hold-to-Charge Heavy Spin Cleave (real Shadowborn mechanic!)
## - Dash-roll tumble with i-frames + afterimage ring
## - Live weapon mesh morph (Steel Longsword <-> glowing violet Phantom Fang)
## - Dynamic Takedown Finisher with hitstop + camera zoom punch + shockwave!
## - Breakable crate/urn smashing, 4 cross-class active skills, AudioManager SFX!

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

@export var move_speed: float = 8.4
@export var dodge_speed: float = 18.0
@export var dodge_duration: float = 0.28
@export var dodge_cooldown: float = 0.48
@export var attack_range: float = 3.6
@export var attack_cooldown: float = 0.26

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
var _charge_ready_notified: bool = false
var _afterimage_timer: float = 0.0
var _footstep_timer: float = 0.0

var _is_dodging: bool = false
var _dodge_timer: float = 0.0
var _dodge_cd_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.FORWARD
var _attack_cd_timer: float = 0.0
var _invulnerable: bool = false
var _takedown_target: Node3D = null
var _interact_target: Node = null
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
	hero_rig.position = Vector3(0, -1.0, 0) # Ground hero feet directly at floor y=0!
	add_child(hero_rig)

	sync_equipped_weapons()
	recompute_stats(true)
	_emit_hud()


func sync_equipped_weapons() -> void:
	if loot:
		weapons = [loot.get_weapon_slot(0), loot.get_weapon_slot(1)]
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


func recompute_stats(refill_vitals: bool = false) -> void:
	stats.set_base("max_hp", 145.0 + float(level - 1) * 20.0)
	stats.set_base("max_mana", 80.0 + float(level - 1) * 8.0)
	stats.set_base("might", 12.0 + float(level - 1) * 3.0)
	stats.set_base("crit_chance", 0.20)
	stats.set_base("life_drain_pct", 0.0)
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


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	input_adapter.tick(delta)
	_dodge_cd_timer = maxf(0.0, _dodge_cd_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_step = 0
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
		velocity = Vector3.ZERO
		move_and_slide()
		if hero_rig:
			hero_rig.set_move_ratio(0.0)
		return

	if _is_dodging:
		_dodge_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0 and hero_rig and hero_rig.has_method("spawn_afterimage"):
			_afterimage_timer = 0.07
			hero_rig.spawn_afterimage(get_parent())
		velocity = _dodge_dir * dodge_speed
		if _dodge_timer <= 0.0:
			_is_dodging = false
			_invulnerable = false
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
				SlashVFXScript.spawn_burst(get_parent(), global_position + Vector3(0, -0.82, 0), Color(0.68, 0.64, 0.56), 2, 1.1)
		velocity = move_dir * move_speed * (0.45 if _is_charging else 1.0)
		if hero_rig:
			hero_rig.set_move_ratio(mr)

	move_and_slide()
	_refresh_contextual_targets()

	# Buffer discrete actions (Hades 120ms input buffer!)
	if Input.is_action_just_pressed("dodge"):
		input_adapter.buffer_action("dodge")
	if Input.is_action_just_pressed("swap_weapon"):
		input_adapter.buffer_action("swap")
	if Input.is_action_just_pressed("potion"):
		input_adapter.buffer_action("potion")
	if Input.is_action_just_pressed("interact"):
		input_adapter.buffer_action("interact")
	for si in range(4):
		var act := "skill_%d" % (si + 1)
		if InputMap.has_action(act) and Input.is_action_just_pressed(act):
			input_adapter.buffer_action(act)

	if input_adapter.has_buffered("dodge") and _dodge_cd_timer <= 0.0 and not _is_dodging:
		input_adapter.consume_buffered("dodge")
		_start_dodge()
	if input_adapter.consume_buffered("swap"):
		swap_weapon()
	if input_adapter.consume_buffered("potion"):
		use_potion()
	if input_adapter.consume_buffered("interact"):
		trigger_contextual_action()
	for si in range(4):
		if input_adapter.consume_buffered("skill_%d" % (si + 1)):
			cast_active_slot(si)

	# Dual-Stick continuous manual aim & fire (zero target lock-on!)
	if input_adapter.is_dual_stick_firing():
		var aim_dir: Vector3 = input_adapter.get_dual_stick_aim_dir()
		if aim_dir.length_squared() > 0.001:
			rotation.y = lerp_angle(rotation.y, atan2(aim_dir.x, aim_dir.z), 20.0 * delta)
		if _attack_cd_timer <= 0.0 and not _is_dodging:
			perform_attack()
	else:
		# PC & Arcade: Tap vs Hold-to-Charge Attack (Shadowborn authentic 0.42s feel!)
		if Input.is_action_just_pressed("attack"):
			_begin_charge_or_attack("pc")
		if _is_charging and (Input.is_action_pressed("attack") or input_adapter.touch_attack_held):
			_charge_time += delta
			charge_progress.emit(clampf(_charge_time / 0.42, 0.0, 1.0))
			if _charge_time >= 0.42 and not _charge_ready_notified:
				_charge_ready_notified = true
				if hero_rig: hero_rig.play_action("charge", 0.6)
				SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, Color(1.0, 0.85, 0.28), 2.1, false)
		if _is_charging and Input.is_action_just_released("attack"):
			release_charge_attack()


func begin_touch_attack() -> void:
	input_adapter.touch_attack_held = true
	_begin_charge_or_attack("arcade")


func release_touch_attack() -> void:
	input_adapter.touch_attack_held = false
	if _is_charging:
		release_charge_attack()


func _begin_charge_or_attack(src: String) -> void:
	if _attack_cd_timer > 0.0:
		input_adapter.buffer_action("attack")
		return
	if src == "pc" and input_adapter.mode == "pc":
		_aim_toward_cursor()
	elif src == "arcade" or input_adapter.mode == "arcade":
		_apply_arcade_soft_cone()
	_is_charging = true
	_charge_time = 0.0
	_charge_ready_notified = false


func release_charge_attack() -> void:
	_is_charging = false
	charge_progress.emit(0.0)
	if _charge_time >= 0.42:
		_perform_charged_spin()
	else:
		perform_attack()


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


func _start_dodge() -> void:
	_is_dodging = true
	_invulnerable = true
	_dodge_timer = dodge_duration
	_dodge_cd_timer = dodge_cooldown
	_is_charging = false
	_afterimage_timer = 0.02
	charge_progress.emit(0.0)
	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
	_dodge_dir = flat_vel.normalized() if flat_vel.length_squared() > 0.05 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if hero_rig: hero_rig.play_action("dodge", dodge_duration)
	play_sfx.emit("dodge")
	SlashVFXScript.spawn_burst(get_parent(), global_position + Vector3(0, -0.5, 0), Color(0.75, 0.78, 0.90), 5, 2.2)

	# Wire Frost-Step affix: dodging chills nearby enemies!
	if loot and loot.has_affix("frost_step"):
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, Color(0.45, 0.88, 1.0), 4.5, true)
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not enemy.is_dead and enemy.is_visible_in_tree() and global_position.distance_to(enemy.global_position) <= 4.5:
				if enemy.has_method("apply_chill"):
					enemy.apply_chill(2.5, 0.60)
		combat_log.emit("Frost-Step chilled nearby foes!")


func swap_weapon() -> void:
	active_weapon_idx = (active_weapon_idx + 1) % weapons.size()
	sync_equipped_weapons()
	var w: Dictionary = weapons[active_weapon_idx]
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
	SlashVFXScript.spawn_burst(get_parent(), global_position, Color(0.35, 0.95, 0.48), 8, 2.6)
	_emit_hud()


func _effective_weapon_dmg(weapon: Dictionary) -> float:
	var b := float(weapon.get("base_damage", 40.0)) + heirloom_bonus_dmg
	if String(weapon.get("damage_type", "physical")) == "psychic":
		b += shatter_bonus_dmg
	return b


func perform_attack() -> void:
	_attack_cd_timer = attack_cooldown
	_combo_reset_timer = 0.95
	_combo_step = (_combo_step % 3) + 1
	var weapon: Dictionary = weapons[active_weapon_idx]
	var w_cat := String(weapon.get("weapon_category", "melee_1h"))
	var dmg_type := String(weapon.get("damage_type", "physical"))
	var is_finisher := (_combo_step == 3)
	var ratio := 1.45 if is_finisher else (1.12 if _combo_step == 2 else 1.0)
	var stag_mult := 1.5 if is_finisher else 1.0
	var w_base := _effective_weapon_dmg(weapon)
	var w_stag := float(weapon.get("stagger", 24.0))
	var w_drain := float(weapon.get("life_drain_pct", 0.0))

	# Basic ranged attack for Crossbow / Wand / Staff (no lock-on — strictly shoots forward!)
	if w_cat in ["crossbow", "wand", "staff"]:
		if hero_rig: hero_rig.play_action("skill" if w_cat != "crossbow" else "combo_1", 0.24)
		var fwd_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		var p_kind := "arrow" if w_cat == "crossbow" else "magic"
		var p_col := Color(0.95, 0.85, 0.55) if dmg_type == "physical" else (Color(0.70, 0.38, 1.0) if dmg_type == "ethereal" else Color(1.0, 0.35, 0.82))
		var shot := Area3D.new()
		shot.set_script(ProjectileScript)
		var on_hit := func(target: Node3D) -> void:
			_deal_hit_to_enemy(target, w_base, ratio * 0.92, dmg_type, w_stag * stag_mult, w_drain)
		shot.setup(fwd_dir, 18.5 if w_cat == "crossbow" else 15.5, int(round(w_base * ratio)), false, "Player", p_col, p_kind, w_stag, on_hit)
		get_parent().add_child(shot)
		shot.global_position = global_position + Vector3(0, 0.95, 0) + fwd_dir * 0.8
		play_sfx.emit("ethereal_slash" if dmg_type != "physical" else "swing_1")
		return

	if hero_rig:
		hero_rig.play_action("combo_%d" % _combo_step, 0.28 if not is_finisher else 0.36)
	var arc_col := Color(0.70, 0.38, 1.0) if dmg_type == "ethereal" else (Color(1.0, 0.35, 0.82) if dmg_type == "psychic" else (Color(1.0, 0.78, 0.28) if is_finisher else Color(0.98, 0.94, 0.80)))
	SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, arc_col, attack_range * (1.0 if is_finisher else 0.78), is_finisher)
	play_sfx.emit("ethereal_slash" if dmg_type == "ethereal" else ("swing_heavy" if is_finisher else "swing_%d" % _combo_step))

	_smash_nearby_breakables(attack_range)
	_ignite_nearby_braziers(attack_range)
	_hit_training_dummies(attack_range, int(round(w_base * ratio)))
	var hit_any := false
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_dead or not enemy.is_visible_in_tree():
			continue
		var reach := attack_range * (1.15 if is_finisher else 1.0)
		if global_position.distance_to(enemy.global_position) <= reach:
			var to_e: Vector3 = enemy.global_position - global_position
			to_e.y = 0.0
			# Generous ~170° forward arc (always hit if point-blank < 1.8m)
			if to_e.length() >= 1.8 and fwd.dot(to_e.normalized()) < -0.10:
				continue
			_deal_hit_to_enemy(enemy, w_base, ratio, dmg_type, w_stag * stag_mult, w_drain)
			hit_any = true
			if not is_finisher:
				break
	if hit_any and is_finisher:
		impact_feel.emit(0.32, 0.045, 0.06)


func _perform_charged_spin() -> void:
	_attack_cd_timer = 0.42
	var weapon: Dictionary = weapons[active_weapon_idx]
	if hero_rig:
		hero_rig.play_action("spin_cleave", 0.38)
	var col := Color(0.75, 0.35, 1.0) if weapon["damage_type"] == "ethereal" else Color(1.0, 0.72, 0.22)
	SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, col, 4.8, true)
	play_sfx.emit("swing_heavy")
	_smash_nearby_breakables(4.8)
	_ignite_nearby_braziers(4.8)
	_hit_training_dummies(4.8, int(round((weapon["base_damage"] + heirloom_bonus_dmg) * 2.15)))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_dead or not enemy.is_visible_in_tree():
			continue
		if global_position.distance_to(enemy.global_position) <= 4.8:
			_deal_hit_to_enemy(enemy, weapon["base_damage"] + heirloom_bonus_dmg, 2.15, weapon["damage_type"], weapon["stagger"] * 1.8, weapon["life_drain_pct"])
	impact_feel.emit(0.45, 0.055, 0.10)
	combat_log.emit("CHARGED SPIN CLEAVE!")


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

	current_mana -= cost
	skill_cooldowns[skill_id] = float(def.get("cooldown", 4.0))
	var rank: int = maxi(1, int(multiclass.invested_ranks.get(skill_id, 1)))
	var rank_bonus: float = 1.0 + float(rank - 1) * 0.18
	var s_color: Color = def.get("color", Color(0.9, 0.7, 0.4))

	if float(def.get("dash_distance", 0.0)) > 0.0:
		var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		SlashVFXScript.spawn_burst(get_parent(), global_position, s_color, 8, 2.8)
		# Physics-safe dash: never tunnel through locked gates, walls, or zone boundaries!
		move_and_collide(fwd * float(def["dash_distance"]))

	if int(def.get("heal_self", 0)) > 0:
		var heal: int = int(round(float(def["heal_self"]) * rank_bonus))
		current_hp = mini(max_hp, current_hp + heal)
		spawn_floating_text.emit(global_position + Vector3(0, 1.9, 0), "+%d" % heal, Color(0.4, 1.0, 0.6), false)

	if bool(def.get("summon_thrall", false)):
		summon_thrall_requested.emit(global_position + Vector3(1.8, 0, 0.8))

	var s_range: float = float(def.get("range", 4.0))
	if hero_rig: hero_rig.play_action("skill", 0.34)
	SlashVFXScript.spawn_slash_arc(get_parent(), global_position, rotation.y, s_color, s_range * 0.9, bool(def.get("is_aoe", false)))
	play_sfx.emit("ethereal_slash" if def["damage_type"] in ["ethereal", "psychic"] else "swing_heavy")
	_smash_nearby_breakables(s_range)
	_ignite_nearby_braziers(s_range)
	var weapon: Dictionary = weapons[active_weapon_idx]
	_hit_training_dummies(s_range, int(round((weapon["base_damage"] + heirloom_bonus_dmg) * float(def["power_ratio"]) * rank_bonus)))
	if bool(def.get("is_aoe", false)):
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if enemy.is_dead or not enemy.is_visible_in_tree():
				continue
			if global_position.distance_to(enemy.global_position) <= s_range:
				_deal_hit_to_enemy(enemy, weapon["base_damage"] + heirloom_bonus_dmg, float(def["power_ratio"]) * rank_bonus, def["damage_type"], float(def["stagger"]), weapon["life_drain_pct"])
	else:
		var target := _find_nearest_enemy(s_range)
		if target != null:
			_deal_hit_to_enemy(target, weapon["base_damage"] + heirloom_bonus_dmg, float(def["power_ratio"]) * rank_bonus, def["damage_type"], float(def["stagger"]), weapon["life_drain_pct"])
	impact_feel.emit(0.28, 0.035, 0.05)
	_emit_hud()


func _deal_hit_to_enemy(target: Node3D, base_dmg: float, power_ratio: float, dmg_type: String, stagger_dmg: float, wpn_drain: float) -> void:
	var might_bonus := float(stats.get_stat("might")) * 0.025
	var crit_chance := float(stats.get_stat("crit_chance")) + (0.10 if _hit_combo_count >= 8 else 0.0)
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
		dmg_type, target.armor, {}, target.is_spectral, drain_pct
	)
	target.apply_damage(hit["final_damage"], stagger_dmg, global_position, false)
	# Chain-Spark affix: 20% chance to arc lightning to a nearby second enemy!
	if loot and loot.has_affix("chain_spark") and randf() < 0.20:
		for other in get_tree().get_nodes_in_group("enemies"):
			if other != target and not other.is_dead and target.global_position.distance_to(other.global_position) < 6.0:
				other.apply_damage(maxi(1, int(hit["final_damage"] * 0.45)), 8.0, target.global_position, false)
				SlashVFXScript.spawn_slash_arc(get_parent(), other.global_position, 0.0, Color(0.42, 0.86, 1.0), 1.8, false)
				break
	if hit["heal_on_hit"] > 0.0:
		current_hp = mini(max_hp, current_hp + int(round(hit["heal_on_hit"])))

	if hit["is_resisted"]:
		play_sfx.emit("hit_resisted")
	elif is_crit:
		play_sfx.emit("hit_crit")
		impact_feel.emit(0.35, 0.045, 0.04)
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
	_invulnerable = true
	if hero_rig: hero_rig.play_action("takedown", 0.42)
	play_sfx.emit("takedown")
	impact_feel.emit(0.75, 0.08, 0.22)
	var dmg: int = int(target.max_hp * 0.45) if target.is_boss else int(target.max_hp)
	SlashVFXScript.spawn_slash_arc(get_parent(), target.global_position, rotation.y, Color(1.0, 0.78, 0.22), 4.2, true)
	spawn_floating_text.emit(target.global_position + Vector3(0, 2.3, 0), "TAKEDOWN %d!" % dmg, Color(1.0, 0.84, 0.22), true)
	target.apply_damage(dmg, 0.0, global_position, true)
	potion_charges = minf(float(max_potions), potion_charges + (0.50 if (loot and loot.has_affix("sunbell_grace")) else 0.25))
	_invulnerable = false
	combat_log.emit("DYNAMIC TAKEDOWN on %s! (+0.25 potion)" % target.enemy_name)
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
	if hero_rig: hero_rig.flash_hit()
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
	_invulnerable = false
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
		SlashVFXScript.spawn_slash_arc(get_parent(), global_position, 0.0, Color(1.0, 0.88, 0.28), 4.0, true)
		spawn_floating_text.emit(global_position + Vector3(0, 2.4, 0), "LEVEL %d!" % level, Color(1.0, 0.88, 0.28), true)
		combat_log.emit("LEVEL UP to %d! (+1 Skill Point)" % level)
	_emit_hud()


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
	if hero_rig:
		hero_rig.set_weapon_visual(weapons[active_weapon_idx]["damage_type"])
	if data.has("multiclass"):
		multiclass.from_dict(data["multiclass"])
	if data.has("loot"):
		loot.from_dict(data["loot"])
	recompute_stats(true)
