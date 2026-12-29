extends Node

## Multi-Persona Deterministic Virtual Player Simulator for Ashen-Oath.
## Instantiates the real game scene (res://scenes/boot/main.tscn), isolates user saves
## via backup/restore, drives real combat/props/skills/bosses/UI/economy across
## 5 distinct player personas, prints a summary table + health/fun verdict, and
## writes structured JSON metrics to user://virtual_playtest_metrics.json and
## res://.agent/scratch/virtual_playtest_metrics.json.
##
## Personas: brawler | caster | explorer | boss_rusher | novice | all
## CLI: --persona=<name|comma-list|all> via OS.get_cmdline_user_args()

const MAIN_SCENE_PATH: String = "res://scenes/boot/main.tscn"
const SAVE_PATH: String = "user://ashen_oath_save.json"
const SAVE_BAK_PATH: String = "user://ashen_oath_save.json.bak"
const METRICS_USER_PATH: String = "user://virtual_playtest_metrics.json"
const METRICS_REPO_DIR: String = "res://.agent/scratch/"
const METRICS_REPO_PATH: String = "res://.agent/scratch/virtual_playtest_metrics.json"

const DamagePipelineScript := preload("res://scripts/combat/damage_pipeline.gd")
const LootSystemScript := preload("res://scripts/loot/loot_system.gd")
const SaveSystemScript := preload("res://scripts/core/save_system.gd")

const ALL_PERSONAS: Array[String] = ["brawler", "caster", "explorer", "boss_rusher", "novice"]

const CASTER_RELEVANT_AFFIXES: Array[String] = ["chain_spark", "soul_reaper", "arcane_echo", "ember_dodge"]
const CASTER_RELEVANT_DMG_TYPES: Array[String] = ["ethereal", "psychic", "fire"]

var _game: Node3D = null
var _player: CharacterBody3D = null

var _save_backup_active: bool = false
var _save_backup_exists: bool = false
var _save_backup_text: String = ""
var _save_bak_backup_exists: bool = false
var _save_bak_backup_text: String = ""

var _active_metrics: Dictionary = {}
var _all_results: Array[Dictionary] = []
var _persona_start_ms: int = 0
var _first_combat_recorded: bool = false
var _first_loot_recorded: bool = false
var _gate_push_stuck_ticks: int = 0
var _fps_frame_deltas: Array[float] = []
var _sampling_fps: bool = false
var _signals_wired: bool = false


func _ready() -> void:
	# Keep driving tests even when the game tree is paused (e.g., modal pause checks).
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run_all")


func _exit_tree() -> void:
	_restore_real_saves()


func _process(delta: float) -> void:
	if _sampling_fps and delta > 0.0001 and delta < 1.0:
		_fps_frame_deltas.append(delta)


func _parse_requested_personas() -> Array[String]:
	var requested: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		var s: String = String(arg)
		if s.begins_with("--persona="):
			var raw: String = s.trim_prefix("--persona=").strip_edges().to_lower()
			if raw == "all" or raw == "":
				return ALL_PERSONAS.duplicate()
			for part in raw.split(","):
				var p: String = String(part).strip_edges()
				if ALL_PERSONAS.has(p) and not requested.has(p):
					requested.append(p)
				elif p != "":
					push_warning("[VP] Unknown persona '%s' ignored" % p)
	if requested.is_empty():
		return ALL_PERSONAS.duplicate()
	return requested


func _backup_real_saves() -> void:
	if _save_backup_active:
		return
	_save_backup_exists = false
	_save_backup_text = ""
	_save_bak_backup_exists = false
	_save_bak_backup_text = ""
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			_save_backup_exists = true
			_save_backup_text = f.get_as_text()
			f.close()
	if FileAccess.file_exists(SAVE_BAK_PATH):
		var fb := FileAccess.open(SAVE_BAK_PATH, FileAccess.READ)
		if fb:
			_save_bak_backup_exists = true
			_save_bak_backup_text = fb.get_as_text()
			fb.close()
	_save_backup_active = true
	_delete_file_if_exists(SAVE_PATH)
	_delete_file_if_exists(SAVE_BAK_PATH)


func _restore_real_saves() -> void:
	if not _save_backup_active:
		return
	_save_backup_active = false
	if _save_backup_exists:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f:
			f.store_string(_save_backup_text)
			f.close()
	else:
		_delete_file_if_exists(SAVE_PATH)

	if _save_bak_backup_exists:
		var fb := FileAccess.open(SAVE_BAK_PATH, FileAccess.WRITE)
		if fb:
			fb.store_string(_save_bak_backup_text)
			fb.close()
	else:
		_delete_file_if_exists(SAVE_BAK_PATH)


func _delete_file_if_exists(user_path: String) -> void:
	if FileAccess.file_exists(user_path):
		var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(user_path))
		if err != OK:
			push_warning("[VP] Failed to remove %s (err=%d)" % [user_path, int(err)])


func _run_all() -> void:
	seed(1337)
	var personas: Array[String] = _parse_requested_personas()
	print("=================================================================")
	print(" ASHEN-OATH VIRTUAL PLAYER SIMULATOR (Personas: %s)" % ", ".join(personas))
	print(" Engine: Godot %s | Renderer: %s" % [
		Engine.get_version_info().get("string", "unknown"),
		RenderingServer.get_current_rendering_method(),
	])
	print("=================================================================")

	_backup_real_saves()

	var main_packed: PackedScene = load(MAIN_SCENE_PATH) as PackedScene
	if main_packed == null:
		push_error("[VP] Failed to load %s" % MAIN_SCENE_PATH)
		_restore_real_saves()
		get_tree().quit(1)
		return

	_game = main_packed.instantiate() as Node3D
	get_tree().root.add_child(_game)
	await _wait_real(0.45)

	_player = _game.get_node_or_null("Player") as CharacterBody3D
	if _player == null or _player.get_script() == null:
		push_error("[VP] Player node or script missing/failed to compile in main.tscn")
		_restore_real_saves()
		get_tree().quit(1)
		return

	_wire_telemetry_signals()

	for i in range(personas.size()):
		var pname: String = personas[i]
		await _run_persona(pname, 1337 + i * 101)

	_sampling_fps = false
	var summary: Dictionary = _build_overall_summary()
	_print_summary_table(summary)
	_write_metrics_json(summary)

	# Clean up scene before exiting so leak counts reflect game teardown cleanly.
	get_tree().paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(_game):
		_game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	_restore_real_saves()

	var exit_code: int = 1 if int(summary["total_errors"]) > 0 else 0
	get_tree().quit(exit_code)


func _wire_telemetry_signals() -> void:
	if _signals_wired:
		return
	_signals_wired = true
	_player.spawn_floating_text.connect(_on_floating_text)
	_player.combo_changed.connect(_on_combo_changed)
	_player.combat_log.connect(_on_combat_log)


func _on_floating_text(_world_pos: Vector3, text_val: String, _color_val: Color, _is_big: bool) -> void:
	if _active_metrics.is_empty():
		return
	if text_val == "DODGED":
		_active_metrics["telegraphed_hits_dodged"] = int(_active_metrics["telegraphed_hits_dodged"]) + 1
	elif text_val.begins_with("-") and text_val.length() > 1:
		var num_str: String = text_val.substr(1)
		if num_str.is_valid_int():
			var amt: int = num_str.to_int()
			_active_metrics["damage_taken"] = int(_active_metrics["damage_taken"]) + amt
			_record_first_combat()
	elif text_val.begins_with("+") and text_val.ends_with("g"):
		_record_first_loot()


func _on_combo_changed(count: int) -> void:
	if _active_metrics.is_empty():
		return
	if count > int(_active_metrics["combo_max"]):
		_active_metrics["combo_max"] = count
	if count > 0:
		_record_first_combat()


func _on_combat_log(msg: String) -> void:
	if _active_metrics.is_empty():
		return
	if msg.begins_with("Looted ["):
		_record_first_loot()


func _record_first_combat() -> void:
	if _first_combat_recorded or _active_metrics.is_empty():
		return
	_first_combat_recorded = true
	_active_metrics["time_to_first_combat"] = _elapsed_persona_sec()


func _record_first_loot() -> void:
	if _first_loot_recorded or _active_metrics.is_empty():
		return
	_first_loot_recorded = true
	_active_metrics["time_to_first_loot"] = _elapsed_persona_sec()


func _elapsed_persona_sec() -> float:
	return float(Time.get_ticks_msec() - _persona_start_ms) / 1000.0


func _new_metrics(persona: String, origin_class: String) -> Dictionary:
	return {
		"persona": persona,
		"origin_class": origin_class,
		"errors": 0,
		"warnings": 0,
		"stuck_ticks": 0,
		"softlocks": 0,
		"time_to_first_combat": -1.0,
		"time_to_first_loot": -1.0,
		"damage_dealt": 0,
		"damage_taken": 0,
		"telegraphed_hits_dodged": 0,
		"telegraphed_hits_taken": 0,
		"unavoidable_hits": 0,
		"combo_max": 0,
		"takedowns_executed": 0,
		"weapon_swaps": 0,
		"wraith_phys_dmg": 0,
		"wraith_ethereal_dmg": 0,
		"wraith_phys_vs_ethereal_ratio": 0.0,
		"skill_uses": 0,
		"skill_hits": 0,
		"skill_whiffs": 0,
		"skill_hit_rate_pct": 0.0,
		"potions_used": 0,
		"loot_drops": 0,
		"class_relevant_loot": 0,
		"class_relevant_loot_pct": 0.0,
		"gold_earned": 0,
		"boss_ttk_sec": -1.0,
		"boss_hp_persisted_on_death": false,
		"secrets_triggered": 0,
		"secrets_total": _compute_total_secrets(),
		"gates_blocked_properly": false,
		"modal_pause_verified": false,
		"fps_avg": 0.0,
		"findings": [] as Array[String],
		"extra": {},
	}


func _compute_total_secrets() -> int:
	var total: int = 0
	for zid in _game.ZONE_META.keys():
		var meta: Dictionary = _game.ZONE_META[zid]
		total += int(meta.get("secrets_total", 0))
	return total


func _err(msg: String) -> void:
	_active_metrics["errors"] = int(_active_metrics["errors"]) + 1
	var findings: Array = _active_metrics["findings"]
	findings.append("[ERR] " + msg)
	print("  [ERR][%s] %s" % [_active_metrics["persona"], msg])


func _warn(msg: String) -> void:
	_active_metrics["warnings"] = int(_active_metrics["warnings"]) + 1
	var findings: Array = _active_metrics["findings"]
	findings.append("[WARN] " + msg)
	print("  [WARN][%s] %s" % [_active_metrics["persona"], msg])


func _info(msg: String) -> void:
	print("  [VP][%s] %s" % [_active_metrics["persona"], msg])


func _reset_world_for_persona(origin_class: String, seed_val: int) -> void:
	seed(seed_val)
	Engine.time_scale = 1.0
	get_tree().paused = false
	_game._close_modal()
	_delete_file_if_exists(SAVE_PATH)
	_delete_file_if_exists(SAVE_BAK_PATH)

	# Remove leftover dynamic boss summons and transient loot orbs/projectiles.
	for e in get_tree().get_nodes_in_group("enemies").duplicate():
		if is_instance_valid(e) and String(e.enemy_uid).begins_with("boss_summon_"):
			e.queue_free()

	for zid in _game.ZONE_META.keys():
		var zr: Node3D = _game.get_zone_root(String(zid))
		for child in zr.get_children().duplicate():
			if child is Node3D and child.get_script() != null:
				var spath: String = String(child.get_script().resource_path)
				if spath.ends_with("loot_drop.gd") or spath.ends_with("projectile.gd") or spath.ends_with("thrall_ai.gd"):
					child.queue_free()

	# Reset quest & save state cleanly.
	_game.save_sys.reset_all_enemies()
	_game.save_sys.secrets_found.clear()
	_game.quest_mgr.keys.clear()
	_game.quest_mgr.codex_unlocked.clear()
	var init_active: Array[String] = ["main_ch1_clapper", "side_rescue_tomas"]
	_game.quest_mgr.active_quests = init_active
	_game.quest_mgr.completed_quests.clear()
	_game.quest_mgr.sunbell_shards = 0
	_game.quest_mgr.death_count = 0
	_game.quest_mgr.last_killer = ""
	_game.quest_mgr.boss_ch1_slain = false
	_game.quest_mgr.boss_ch2_slain = false
	_game.quest_mgr.boss_ch3_slain = false
	_game.quest_mgr.boss_ch4_slain = false
	_game.quest_mgr.boss_ch5_slain = false
	_game.quest_mgr.tomas_freed = false
	_game.quest_mgr.companion_enabled = true
	_game.quest_mgr.well_tosses = 0
	_game.quest_mgr.brazier_lit_ids.clear()
	_game.quest_mgr.opened_gates.clear()
	_game.quest_mgr.opened_chests.clear()
	_game.quest_mgr.broken_walls.clear()
	_game.quest_mgr.cleared_shrines.clear()
	_game.quest_mgr.aligned_mirrors.clear()
	_game.quest_mgr.mirrors_aligned = 0
	_game.quest_mgr.ending_choice = ""
	_game.quest_mgr.ng_plus_level = 0
	_game.quest_mgr.heirloom_bonus_dmg = 0.0
	_game.quest_mgr.retired_heroes.clear()
	var init_visited: Array[String] = ["sanctuary", "courtyard", "swamp"]
	_game.quest_mgr.visited_zones = init_visited

	# Reset weapons back to default fresh-game stats (typed Array[Dictionary] matches PlayerController).
	var default_weapons: Array[Dictionary] = [
		{"name": "Iron Longsword", "damage_type": "physical", "base_damage": 40.0, "stagger": 24.0, "life_drain_pct": 0.0},
		{"name": "Phantom Fang", "damage_type": "ethereal", "base_damage": 38.0, "stagger": 20.0, "life_drain_pct": 6.0},
	]
	_player.weapons = default_weapons
	_player.active_weapon_idx = 0
	_player.skill_cooldowns.clear()
	_player.heirloom_bonus_dmg = 0.0
	_player.level = 1
	_player.xp = 0
	_player.xp_needed = 100
	_player.loot.inventory.clear()
	_player.loot.equipped_armor.clear()
	var default_gems: Array[String] = ["ruby", "emerald"]
	_player.loot.gems = default_gems
	_player.loot.create_starter_items()
	_player.loot.gold = 200
	_player.set_origin_class(origin_class)
	_player.reset_hit_combo()
	_player.full_heal()

	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not String(e.enemy_uid).begins_with("boss_summon_"):
			if e.has_meta("base_max_hp"):
				e.max_hp = int(e.get_meta("base_max_hp"))
			if e.has_meta("base_dmg"):
				e.attack_damage = int(e.get_meta("base_dmg"))
			e.respawn_full()

	_game._title_selected_class = origin_class
	_game._start_game(false)
	await _wait_frames(3)


func _run_persona(persona: String, seed_val: int) -> void:
	var origin_class: String = "vanguard"
	if persona == "caster":
		origin_class = "voidweaver"
	elif persona == "explorer":
		origin_class = "nightstalker"

	print("\n--- Running persona: %s (%s) ---" % [persona.to_upper(), origin_class])
	_active_metrics = _new_metrics(persona, origin_class)
	_first_combat_recorded = false
	_first_loot_recorded = false
	_gate_push_stuck_ticks = 0
	_fps_frame_deltas.clear()
	_sampling_fps = true
	_persona_start_ms = Time.get_ticks_msec()

	await _reset_world_for_persona(origin_class, seed_val)
	var gold_start: int = int(_player.loot.gold)

	match persona:
		"brawler":
			await _persona_brawler()
		"caster":
			await _persona_caster()
		"explorer":
			await _persona_explorer()
		"boss_rusher":
			await _persona_boss_rusher()
		"novice":
			await _persona_novice()

	_sampling_fps = false
	var gold_delta: int = int(_player.loot.gold) - gold_start
	if gold_delta > 0:
		_active_metrics["gold_earned"] = int(_active_metrics["gold_earned"]) + gold_delta
	_active_metrics["fps_avg"] = _compute_avg_fps()

	var s_uses: int = int(_active_metrics["skill_uses"])
	if s_uses > 0:
		_active_metrics["skill_hit_rate_pct"] = snappedf(100.0 * float(_active_metrics["skill_hits"]) / float(s_uses), 0.1)

	var l_drops: int = int(_active_metrics["loot_drops"])
	if l_drops > 0:
		_active_metrics["class_relevant_loot_pct"] = snappedf(100.0 * float(_active_metrics["class_relevant_loot"]) / float(l_drops), 0.1)

	var wp_dmg: int = int(_active_metrics["wraith_phys_dmg"])
	var we_dmg: int = int(_active_metrics["wraith_ethereal_dmg"])
	if wp_dmg > 0:
		_active_metrics["wraith_phys_vs_ethereal_ratio"] = snappedf(float(we_dmg) / float(wp_dmg), 0.01)

	_all_results.append(_active_metrics.duplicate(true))
	_info("Finished %s in %.2fs | dmg_dealt=%d dmg_taken=%d errors=%d warnings=%d fps=%.1f" % [
		persona, _elapsed_persona_sec(),
		int(_active_metrics["damage_dealt"]),
		int(_active_metrics["damage_taken"]),
		int(_active_metrics["errors"]),
		int(_active_metrics["warnings"]),
		float(_active_metrics["fps_avg"]),
	])


func _compute_avg_fps() -> float:
	if _fps_frame_deltas.is_empty():
		return float(Engine.get_frames_per_second())
	var total: float = 0.0
	for d in _fps_frame_deltas:
		total += d
	var avg_delta: float = total / float(_fps_frame_deltas.size())
	if avg_delta <= 0.0001:
		return 0.0
	return snappedf(1.0 / avg_delta, 0.1)


func _wait_real(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().physics_frame


func _face_toward(target_pos: Vector3) -> void:
	var to_t: Vector3 = target_pos - _player.global_position
	to_t.y = 0.0
	if to_t.length_squared() > 0.0001:
		_player.rotation.y = atan2(to_t.x, to_t.z)


func _walk_toward(target: Vector3, max_sec: float = 2.0, stop_dist: float = 1.8, is_intentional_push: bool = false) -> Dictionary:
	var start_pos: Vector3 = _player.global_position
	var elapsed: float = 0.0
	var stuck: int = 0
	var last_pos: Vector3 = start_pos
	while elapsed < max_sec:
		var delta_v: Vector3 = target - _player.global_position
		delta_v.y = 0.0
		if delta_v.length() <= stop_dist:
			break
		var dir: Vector3 = delta_v.normalized()
		_player.rotation.y = atan2(dir.x, dir.z)
		_player.velocity = dir * _player.move_speed
		_player.move_and_slide()
		if _player.hero_rig:
			_player.hero_rig.set_move_ratio(1.0)
		await get_tree().physics_frame
		var dt: float = get_physics_process_delta_time()
		elapsed += dt
		if _player.global_position.distance_to(last_pos) < 0.01:
			stuck += 1
		last_pos = _player.global_position
	_player.velocity = Vector3.ZERO
	if _player.hero_rig:
		_player.hero_rig.set_move_ratio(0.0)
	if is_intentional_push:
		_gate_push_stuck_ticks += stuck
	else:
		_active_metrics["stuck_ticks"] = int(_active_metrics["stuck_ticks"]) + stuck
	return {
		"dist_moved": start_pos.distance_to(_player.global_position),
		"dist_remaining": _player.global_position.distance_to(target),
		"stuck_ticks": stuck,
	}


func _find_living_enemies_in_zone(zid: String) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and String(e.zone_id) == zid and not bool(e.is_dead) and not bool(e.is_boss):
			out.append(e as Node3D)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return _player.global_position.distance_to(a.global_position) < _player.global_position.distance_to(b.global_position)
	)
	return out


func _sum_zone_enemy_hp(zid: String) -> int:
	var s: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and String(e.zone_id) == zid and not bool(e.is_dead):
			s += int(e.current_hp)
	return s


func _collect_all_loot_orbs_in_zone(zid: String) -> int:
	var seen_ids: Dictionary = {}
	var collected_count: int = 0
	var zr: Node3D = _game.get_zone_root(zid)
	var elapsed: float = 0.0
	while elapsed < 0.70:
		var remaining: Array[Node3D] = []
		for child in zr.get_children():
			if is_instance_valid(child) and child.get_script() != null:
				var spath: String = String(child.get_script().resource_path)
				if spath.ends_with("loot_drop.gd"):
					remaining.append(child as Node3D)
					var iid: int = child.get_instance_id()
					if not seen_ids.has(iid):
						seen_ids[iid] = true
						collected_count += 1
						_record_first_loot()
		if remaining.is_empty():
			break
		_player.global_position = remaining[0].global_position
		await _wait_real(0.08)
		elapsed += 0.08
	return collected_count


func _find_interactable(itype: String) -> Node:
	for p in get_tree().get_nodes_in_group("interactables"):
		if is_instance_valid(p) and String(p.interact_type) == itype:
			return p
	return null


func _is_item_caster_relevant(item: Dictionary) -> bool:
	var slot: String = String(item.get("slot", ""))
	var dtype: String = String(item.get("damage_type", "physical"))
	var affix: String = String(item.get("affix", ""))
	if float(item.get("focus_bonus", 0.0)) > 0.0:
		return true
	if slot == "weapon" and CASTER_RELEVANT_DMG_TYPES.has(dtype):
		return true
	if CASTER_RELEVANT_AFFIXES.has(affix):
		return true
	return false


# ==================== PERSONA 1: BRAWLER (Vanguard / melee) ====================
func _persona_brawler() -> void:
	_game._teleport_to_zone("courtyard")
	await _wait_real(0.25)

	var enemies: Array[Node3D] = _find_living_enemies_in_zone("courtyard")
	if enemies.is_empty():
		_err("No living enemies found in courtyard for brawler")
		return

	# Approach first enemy naturally to measure time-to-first-combat.
	var target: Node3D = enemies[0]
	await _walk_toward(target.global_position, 2.5, 2.6)
	_face_toward(target.global_position)

	# 1) Aggressive 3-hit melee combo chain.
	var hp_before: int = int(target.current_hp)
	for step in range(3):
		if target.is_dead:
			break
		_face_toward(target.global_position)
		_player.perform_attack()
		_record_first_combat()
		await _wait_real(0.28)
	var combo_dmg: int = maxi(0, hp_before - int(target.current_hp))
	_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + combo_dmg
	_info("3-hit combo dealt %d dmg to %s (combo_max=%d)" % [combo_dmg, target.enemy_name, int(_active_metrics["combo_max"])])

	# 2) Charged spin cleave test against next living enemy cluster.
	enemies = _find_living_enemies_in_zone("courtyard")
	if not enemies.is_empty():
		var spin_target: Node3D = enemies[0]
		_player.global_position = spin_target.global_position + Vector3(0.0, 0.0, 2.4)
		_face_toward(spin_target.global_position)
		var total_hp_pre: int = _sum_zone_enemy_hp("courtyard")
		_player._perform_charged_spin()
		_record_first_combat()
		await _wait_real(0.2)
		var spin_dmg: int = maxi(0, total_hp_pre - _sum_zone_enemy_hp("courtyard"))
		_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + spin_dmg
		_info("Charged spin cleave dealt %d AoE dmg" % spin_dmg)
		if spin_dmg <= 0:
			_warn("Charged spin cleave dealt 0 damage at 2.4m range")

	# 3) Dodge telegraph check: wait for windup, dodge during active window.
	enemies = _find_living_enemies_in_zone("courtyard")
	if not enemies.is_empty():
		var dueler: Node3D = enemies[0]
		_player.global_position = dueler.global_position + Vector3(0.0, 0.0, 1.9)
		_face_toward(dueler.global_position)
		var pre_dodge_hp: int = int(_player.current_hp)
		var pre_dodged: int = int(_active_metrics["telegraphed_hits_dodged"])
		var saw_windup: bool = false
		var dodge_t: float = 0.0
		while dodge_t < 3.0 and not dueler.is_dead:
			if String(dueler._state) == "windup" and float(dueler._state_timer) <= 0.22:
				saw_windup = true
				if not bool(_player._is_dodging) and float(_player._dodge_cd_timer) <= 0.0:
					_player._start_dodge()
			await get_tree().physics_frame
			dodge_t += get_physics_process_delta_time()
			if int(_active_metrics["telegraphed_hits_dodged"]) > pre_dodged:
				break
		if int(_player.current_hp) < pre_dodge_hp and saw_windup:
			_active_metrics["telegraphed_hits_taken"] = int(_active_metrics["telegraphed_hits_taken"]) + 1
		_info("Telegraph dodge probe: saw_windup=%s dodged=%d taken=%d" % [
			str(saw_windup),
			int(_active_metrics["telegraphed_hits_dodged"]),
			int(_active_metrics["telegraphed_hits_taken"]),
		])

	# 4) Contextual Takedown execution on a low-HP / staggered enemy.
	enemies = _find_living_enemies_in_zone("courtyard")
	if not enemies.is_empty():
		var td_target: Node3D = enemies[0]
		_player.global_position = td_target.global_position + Vector3(0.0, 0.0, 1.8)
		_face_toward(td_target.global_position)
		if not td_target.can_be_taken_down():
			td_target.apply_damage(int(td_target.max_hp * 0.80), float(td_target.max_stagger), _player.global_position, false)
		await _wait_frames(3)
		if _player._takedown_target != null:
			var pre_td_hp: int = int(_player._takedown_target.current_hp)
			_player.trigger_contextual_action()
			_active_metrics["takedowns_executed"] = int(_active_metrics["takedowns_executed"]) + 1
			_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + pre_td_hp
			_info("Executed contextual Takedown (%d dmg)" % pre_td_hp)
		else:
			_warn("Player failed to detect eligible Takedown target at 1.8m")

	# 5) Active Vanguard skill usage (Shield Bash & Cleave Arc).
	enemies = _find_living_enemies_in_zone("courtyard")
	if not enemies.is_empty():
		_player.global_position = enemies[0].global_position + Vector3(0.0, 0.0, 2.5)
		_face_toward(enemies[0].global_position)
		for slot_idx in [0, 1]:
			var hp_pre: int = _sum_zone_enemy_hp("courtyard")
			_active_metrics["skill_uses"] = int(_active_metrics["skill_uses"]) + 1
			_player.cast_active_slot(slot_idx)
			await _wait_real(0.18)
			var dealt: int = maxi(0, hp_pre - _sum_zone_enemy_hp("courtyard"))
			_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + dealt
			if dealt > 0:
				_active_metrics["skill_hits"] = int(_active_metrics["skill_hits"]) + 1
			else:
				_active_metrics["skill_whiffs"] = int(_active_metrics["skill_whiffs"]) + 1

	# Collect any courtyard loot dropped.
	var looted_ct: int = await _collect_all_loot_orbs_in_zone("courtyard")
	_active_metrics["loot_drops"] = int(_active_metrics["loot_drops"]) + looted_ct

	# 6) Weapon swap vs spectral Wraith in Abandoned Crypt (nave).
	_game._teleport_to_zone("nave")
	await _wait_real(0.25)
	var wraith: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and String(e.zone_id) == "nave" and bool(e.is_spectral) and not bool(e.is_dead):
			wraith = e as Node3D
			break
	if wraith != null:
		_player.active_weapon_idx = 0 # Physical Iron Longsword
		_player.global_position = wraith.global_position + Vector3(0.0, 0.0, 2.0)
		_face_toward(wraith.global_position)
		var hp0: int = int(wraith.current_hp)
		_player.perform_attack()
		await _wait_real(0.32)
		var phys_dmg: int = maxi(0, hp0 - int(wraith.current_hp))
		_player.swap_weapon() # Ethereal Phantom Fang
		_active_metrics["weapon_swaps"] = int(_active_metrics["weapon_swaps"]) + 1
		var hp1: int = int(wraith.current_hp)
		_player.perform_attack()
		await _wait_real(0.32)
		var eth_dmg: int = maxi(0, hp1 - int(wraith.current_hp))
		_active_metrics["wraith_phys_dmg"] = phys_dmg
		_active_metrics["wraith_ethereal_dmg"] = eth_dmg
		_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + phys_dmg + eth_dmg
		_info("Wraith Phys=%d vs Ethereal=%d (ratio=%.2fx)" % [
			phys_dmg, eth_dmg,
			(float(eth_dmg) / float(maxi(1, phys_dmg))),
		])
		if eth_dmg <= phys_dmg:
			_err("Ethereal weapon (%d) did not out-damage Physical (%d) on spectral Wraith!" % [eth_dmg, phys_dmg])
	else:
		_err("No spectral Wraith found in nave for weapon-swap test")

	# 7) Potion usage check.
	if int(_player.current_hp) >= int(_player.max_hp):
		_player.take_damage(int(_player.max_hp * 0.5), "Virtual Trap")
	var pre_pot: float = float(_player.potion_charges)
	var pre_hp: int = int(_player.current_hp)
	_player.use_potion()
	if float(_player.potion_charges) < pre_pot and int(_player.current_hp) > pre_hp:
		_active_metrics["potions_used"] = int(_active_metrics["potions_used"]) + 1
		_info("Potion healed %d -> %d HP (charges %.2f -> %.2f)" % [pre_hp, int(_player.current_hp), pre_pot, float(_player.potion_charges)])
	else:
		_err("Potion failed to heal player or consume charge!")


# ==================== PERSONA 2: CASTER (Voidweaver / ranged-spell) ====================
func _persona_caster() -> void:
	_game._teleport_to_zone("courtyard")
	await _wait_real(0.25)

	# Grant extra mana/levels? Keep realistic Lv.1 Voidweaver first!
	var caster_bar: Array = _player.multiclass.active_bar
	_info("Voidweaver active bar: %s | max_mana=%d" % [str(caster_bar), int(_player.max_mana)])

	# Test kiting + casting skills at realistic caster distances (4.0m - 7.5m) WITHOUT soft lock-on.
	var test_distances: Array[float] = [4.2, 5.2, 6.0, 6.8, 7.6]
	var enemies: Array[Node3D] = _find_living_enemies_in_zone("courtyard")
	if enemies.is_empty():
		_err("No living enemies in courtyard for caster")
		return

	var kite_target: Node3D = enemies[0]
	var skill_log: Array[Dictionary] = []
	var basic_log: Array[Dictionary] = []
	var basic_hits: int = 0
	var basic_whiffs: int = 0
	var basic_tests: int = 0

	for i in range(test_distances.size()):
		if kite_target.is_dead:
			enemies = _find_living_enemies_in_zone("courtyard")
			if enemies.is_empty():
				break
			kite_target = enemies[0]
		var dist: float = test_distances[i]
		# Position slightly offset so we test pure unassisted facing / aim angle without soft lock-on.
		_player.global_position = kite_target.global_position + Vector3(0.0, 0.0, dist)
		_player.rotation.y = 0.0 # Face straight away/default (simulates player kiting backward without cursor aim)
		_player.current_mana = _player.max_mana
		_player.skill_cooldowns.clear()
		_player._attack_cd_timer = 0.0

		# 1) Test basic LMB attack while kiting at range (waits 0.55s so ranged bolts can travel up to 7.6m).
		var basic_hp_pre: int = _sum_zone_enemy_hp("courtyard")
		_player.perform_attack()
		await _wait_real(0.55)
		basic_tests += 1
		var basic_dmg: int = maxi(0, basic_hp_pre - _sum_zone_enemy_hp("courtyard"))
		_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + basic_dmg
		var basic_hit: bool = basic_dmg > 0
		if basic_hit:
			basic_hits += 1
			_record_first_combat()
		else:
			basic_whiffs += 1
		basic_log.append({"dist_m": dist, "hit": basic_hit, "dmg": basic_dmg})

		# Refresh target if basic bolt finished it
		if kite_target.is_dead:
			enemies = _find_living_enemies_in_zone("courtyard")
			if enemies.is_empty():
				break
			kite_target = enemies[0]
			_player.global_position = kite_target.global_position + Vector3(0.0, 0.0, dist)
			_player.rotation.y = 0.0

		# 2) Cast alternating Voidweaver skills (0=rift_pulse, 1=soul_siphon), allowing projectile travel time.
		var slot: int = i % 2
		var skill_id: String = String(_player.multiclass.active_bar[slot])
		var hp_pre: int = _sum_zone_enemy_hp("courtyard")
		_active_metrics["skill_uses"] = int(_active_metrics["skill_uses"]) + 1
		_player.cast_active_slot(slot)
		await _wait_real(0.55)
		var dmg: int = maxi(0, hp_pre - _sum_zone_enemy_hp("courtyard"))
		_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + dmg
		var did_hit: bool = dmg > 0
		if did_hit:
			_active_metrics["skill_hits"] = int(_active_metrics["skill_hits"]) + 1
			_record_first_combat()
		else:
			_active_metrics["skill_whiffs"] = int(_active_metrics["skill_whiffs"]) + 1
		skill_log.append({"skill": skill_id, "dist_m": dist, "hit": did_hit, "dmg": dmg})

	var looted: int = await _collect_all_loot_orbs_in_zone("courtyard")

	# Also audit class-weighted loot relevance across 40 deterministic rolls!
	var sample_size: int = 40
	var relevant_count: int = 0
	var phys_weapons: int = 0
	var magic_weapons: int = 0
	var armor_drops: int = 0
	var affix_hits: int = 0
	for _k in range(sample_size):
		var item: Dictionary = _player.loot.generate_loot(_player.level, "", _player.origin_class)
		var slot_k: String = String(item.get("slot", ""))
		var dtype_k: String = String(item.get("damage_type", "physical"))
		if slot_k == "weapon":
			if dtype_k == "physical":
				phys_weapons += 1
			else:
				magic_weapons += 1
		else:
			armor_drops += 1
		if _is_item_caster_relevant(item):
			relevant_count += 1
			if CASTER_RELEVANT_AFFIXES.has(String(item.get("affix", ""))):
				affix_hits += 1

	_active_metrics["loot_drops"] = sample_size
	_active_metrics["class_relevant_loot"] = relevant_count
	var rel_pct: float = 100.0 * float(relevant_count) / float(sample_size)
	var basic_hit_pct: float = (100.0 * float(basic_hits) / float(basic_tests)) if basic_tests > 0 else 0.0
	var skill_uses_c: int = int(_active_metrics["skill_uses"])
	var skill_hit_pct: float = (100.0 * float(_active_metrics["skill_hits"]) / float(skill_uses_c)) if skill_uses_c > 0 else 0.0
	_info("Caster ranged basic hit rate: %d/%d (%.1f%%) | Skill hit rate: %d/%d (%.1f%%)" % [
		basic_hits, basic_tests, basic_hit_pct,
		int(_active_metrics["skill_hits"]), skill_uses_c, skill_hit_pct,
	])
	_info("Caster loot relevance: %d/%d (%.1f%%) | phys_wpn=%d magic_wpn=%d armor=%d caster_affix=%d" % [
		relevant_count, sample_size, rel_pct, phys_weapons, magic_weapons, armor_drops, affix_hits,
	])
	if rel_pct < 35.0:
		_warn("Low caster/Focus loot relevance (%.1f%% < 35%% target) — LootSystem has no class weighting or Focus/Mana armor stats" % rel_pct)
	if basic_tests > 0 and basic_hit_pct < 60.0:
		_warn("Voidweaver basic attack hit only %d/%d (%.1f%%) at kiting range (4.2–7.6m)" % [basic_hits, basic_tests, basic_hit_pct])
	if skill_uses_c > 0 and skill_hit_pct < 60.0:
		_warn("Voidweaver skill hit rate low: %d/%d (%.1f%%) at kiting range (4.2–7.6m)" % [int(_active_metrics["skill_hits"]), skill_uses_c, skill_hit_pct])

	_active_metrics["extra"] = {
		"basic_log": basic_log,
		"skill_log": skill_log,
		"combat_loot_orbs": looted,
		"basic_hits_at_range": basic_hits,
		"basic_whiffs_at_range": basic_whiffs,
		"basic_tests": basic_tests,
		"basic_hit_rate_pct": snappedf(basic_hit_pct, 0.1),
		"skill_hit_rate_pct": snappedf(skill_hit_pct, 0.1),
		"loot_audit": {
			"sample_size": sample_size,
			"relevant_count": relevant_count,
			"relevant_pct": snappedf(rel_pct, 0.1),
			"phys_weapons": phys_weapons,
			"magic_weapons": magic_weapons,
			"armor_drops": armor_drops,
			"caster_affix_drops": affix_hits,
		},
	}


# ==================== PERSONA 3: EXPLORER (Nightstalker / secret-hunter) ====================
func _persona_explorer() -> void:
	var props_report: Dictionary = {}

	# ---------- COURTYARD ----------
	_game._teleport_to_zone("courtyard")
	await _wait_real(0.25)

	# 1) Locked gate flanking collision test (crypt_gate without Chapel Key)
	var gate_ok_ct: bool = await _test_locked_gate("crypt_gate", Vector3(140.0, 1.0, -20.5), -24.5, 140.0)
	props_report["locked_gate_crypt"] = gate_ok_ct

	# 2) Hungry Well (3x 50g tosses -> Relic + secret + idempotency)
	_player.loot.gold = 200
	var well_prop: Node = _find_interactable("hungry_well")
	var well_ok: bool = false
	if well_prop != null:
		var bag_pre: int = _player.loot.inventory.size()
		for _w in range(3):
			_game._on_interacted_prop(well_prop)
		var bag_post: int = _player.loot.inventory.size()
		var gold_after_3: int = int(_player.loot.gold)
		var secret_marked: bool = bool(_game.save_sys.secrets_found.has("courtyard:hungry_well"))
		well_ok = (gold_after_3 == 50 and bag_post == bag_pre + 1 and secret_marked and int(_game.quest_mgr.well_tosses) == 3)
		if not well_ok:
			_err("Hungry Well reward/state mismatch: gold=%d bag_delta=%d secret=%s tosses=%d" % [gold_after_3, bag_post - bag_pre, str(secret_marked), int(_game.quest_mgr.well_tosses)])
	else:
		_err("Missing hungry_well interactable")
	props_report["hungry_well"] = well_ok

	# 3) Sword in the Stone (secret_sword -> +1 oath shard, relic item, gold orb, secret)
	var sword_prop: Node = _find_interactable("secret_sword")
	var sword_ok: bool = false
	if sword_prop != null:
		var sh_pre: int = int(_player.multiclass.oath_shards)
		var bag_pre_s: int = _player.loot.inventory.size()
		_game._on_interacted_prop(sword_prop)
		# Retry to confirm idempotency
		_game._on_interacted_prop(sword_prop)
		var sh_post: int = int(_player.multiclass.oath_shards)
		var bag_post_s: int = _player.loot.inventory.size()
		var sw_secret: bool = bool(_game.save_sys.secrets_found.has("courtyard:relic_sword"))
		sword_ok = (sh_post == sh_pre + 1 and bag_post_s == bag_pre_s + 1 and sw_secret)
		if not sword_ok:
			_err("Sword in Stone payout/idempotency issue: shards +%d bag +%d secret=%s" % [sh_post - sh_pre, bag_post_s - bag_pre_s, str(sw_secret)])
		await _collect_all_loot_orbs_in_zone("courtyard")
	else:
		_err("Missing secret_sword interactable")
	props_report["sword_in_stone"] = sword_ok

	# 4) Cracked Wall (3-hit shatter via player attacks)
	var cracked_ok: bool = false
	var cwalls: Array = get_tree().get_nodes_in_group("cracked_walls")
	var target_cw: Node3D = null
	for cw in cwalls:
		if is_instance_valid(cw) and cw.is_visible_in_tree():
			target_cw = cw as Node3D
			break
	if target_cw != null:
		var wid: String = String(target_cw.wall_id)
		_player.global_position = target_cw.global_position + Vector3(-1.8, 1.0, 0.0)
		_face_toward(target_cw.global_position)
		for _h in range(4):
			_player.perform_attack()
			await _wait_real(0.14)
		cracked_ok = bool(_game.quest_mgr.broken_walls.has(wid))
		if not cracked_ok:
			_err("Cracked wall '%s' did NOT shatter after 4 attacks!" % wid)
	else:
		_err("No visible cracked_walls found in courtyard")
	props_report["cracked_wall"] = cracked_ok

	# 5) Explosive Cask (single strike -> fuse -> detonation)
	var cask_ok: bool = false
	var casks: Array = get_tree().get_nodes_in_group("explosive_casks")
	var target_cask: Node3D = null
	for ck in casks:
		if is_instance_valid(ck) and ck.is_visible_in_tree():
			target_cask = ck as Node3D
			break
	if target_cask != null:
		_player.global_position = target_cask.global_position + Vector3(-1.8, 1.0, 0.0)
		_face_toward(target_cask.global_position)
		_player.perform_attack()
		await _wait_real(0.45)
		cask_ok = (not is_instance_valid(target_cask)) or bool(target_cask.is_broken)
		if not cask_ok:
			_err("Explosive cask did NOT detonate after attack + fuse wait!")
	else:
		_err("No visible explosive_casks found in courtyard")
	props_report["explosive_cask"] = cask_ok

	# 6) Treasure Chest ([E] dispatch -> reward orbs + quest_mgr.opened_chests)
	var chest_ok: bool = false
	var chests: Array = get_tree().get_nodes_in_group("chests")
	var target_ch: Node = null
	for ch in chests:
		if is_instance_valid(ch) and ch.is_visible_in_tree() and ch.can_interact():
			target_ch = ch
			break
	if target_ch != null:
		var cid: String = String(target_ch.chest_id)
		var bag_pre_c: int = _player.loot.inventory.size()
		var gold_pre_c: int = int(_player.loot.gold)
		_game._on_interacted_prop(target_ch)
		await _collect_all_loot_orbs_in_zone("courtyard")
		var opened_ok: bool = bool(_game.quest_mgr.opened_chests.has(cid))
		var reward_ok: bool = (_player.loot.inventory.size() > bag_pre_c) and (int(_player.loot.gold) > gold_pre_c)
		chest_ok = opened_ok and reward_ok
		if not opened_ok:
			_err("Treasure chest '%s' [E] dispatch did not open it!" % cid)
		elif not reward_ok:
			_err("Treasure chest '%s' opened without full gold+item payout (gold +%d bag +%d)" % [cid, int(_player.loot.gold) - gold_pre_c, _player.loot.inventory.size() - bag_pre_c])
		else:
			_active_metrics["loot_drops"] = int(_active_metrics["loot_drops"]) + 1
	else:
		_err("No interactable treasure chest found in courtyard")
	props_report["chest"] = chest_ok

	# 7) Lore Stone ([E] dispatch -> Codex unlock + 25 XP)
	var lore_ok: bool = false
	var lore_prop: Node = _find_interactable("lore_lore_02_sexton")
	if lore_prop == null:
		for p in get_tree().get_nodes_in_group("interactables"):
			if is_instance_valid(p) and String(p.interact_type).begins_with("lore_"):
				lore_prop = p
				break
	if lore_prop != null:
		var lid: String = String(lore_prop.interact_type).trim_prefix("lore_")
		var xp_pre: int = int(_player.xp) + (int(_player.level) - 1) * 100
		_game._on_interacted_prop(lore_prop)
		var xp_post: int = int(_player.xp) + (int(_player.level) - 1) * 100
		_game._close_modal()
		lore_ok = bool(_game.quest_mgr.codex_unlocked.has(lid)) and (xp_post >= xp_pre + 25 or int(_player.level) > 1)
		if not lore_ok:
			_err("Lore stone '%s' failed codex unlock or XP grant!" % lid)
	else:
		_err("No lore stone interactable found")
	props_report["lore_stone"] = lore_ok

	# ---------- ABANDONED CRYPT (nave) ----------
	_game._teleport_to_zone("nave")
	await _wait_real(0.25)

	# 8) Twin Braziers ([E] dispatch)
	var brazier_ok: bool = false
	var braziers: Array = get_tree().get_nodes_in_group("braziers")
	for br in braziers:
		if is_instance_valid(br):
			_game._on_interacted_prop(br)
	brazier_ok = (_game.quest_mgr.brazier_lit_ids.size() >= 2)
	if not brazier_ok:
		_err("Seal Braziers failed to light via [E] (%d/2)" % _game.quest_mgr.brazier_lit_ids.size())
	props_report["braziers"] = brazier_ok

	# 9) Sliding Bookcase Lever (secret_lever -> wall slides, gem, XP, secret)
	var lever_ok: bool = false
	var lever_prop: Node = _find_interactable("secret_lever")
	if lever_prop != null:
		var gem_pre: int = _player.loot.gems.size()
		var wall_x_pre: float = _game._sliding_wall.position.x if _game._sliding_wall != null else 0.0
		_game._on_interacted_prop(lever_prop)
		await _wait_real(0.2)
		var wall_moved: bool = (_game._sliding_wall != null and _game._sliding_wall.position.x < wall_x_pre - 0.1)
		var lv_secret: bool = bool(_game.save_sys.secrets_found.has("nave:bookcase_wall"))
		lever_ok = lv_secret and (_player.loot.gems.size() == gem_pre + 1) and wall_moved
		if not lever_ok:
			_err("Sliding bookcase failed: secret=%s gem+%d wall_moved=%s" % [str(lv_secret), _player.loot.gems.size() - gem_pre, str(wall_moved)])
	else:
		_err("Missing secret_lever interactable")
	props_report["sliding_bookcase"] = lever_ok

	# ---------- SUNKEN MIRE (swamp) ----------
	_game._teleport_to_zone("swamp")
	await _wait_real(0.25)
	var gate_ok_sw: bool = await _test_locked_gate("abbey_gate", Vector3(0.0, 1.0, -159.0), -162.5, 0.0)
	props_report["locked_gate_abbey"] = gate_ok_sw
	_active_metrics["gates_blocked_properly"] = gate_ok_ct and gate_ok_sw

	# ---------- VAELOR'S LAB (lab) ----------
	_game._teleport_to_zone("lab")
	await _wait_real(0.25)

	# 10) Mirror Puzzle ([E] dispatch -> aligned==2, +1 oath shard, Mythic item)
	var mirror_ok: bool = false
	var mirrors: Array = get_tree().get_nodes_in_group("mirrors")
	var sh_pre_m: int = int(_player.multiclass.oath_shards)
	var bag_pre_m: int = _player.loot.inventory.size()
	for mr in mirrors:
		var tries: int = 0
		while is_instance_valid(mr) and mr.can_interact() and tries < 5:
			_game._on_interacted_prop(mr)
			tries += 1
	mirror_ok = (int(_game.quest_mgr.mirrors_aligned) >= 2 and int(_player.multiclass.oath_shards) == sh_pre_m + 1 and _player.loot.inventory.size() == bag_pre_m + 1)
	if not mirror_ok:
		_err("Mirror puzzle failed payout: aligned=%d shards+%d bag+%d" % [int(_game.quest_mgr.mirrors_aligned), int(_player.multiclass.oath_shards) - sh_pre_m, _player.loot.inventory.size() - bag_pre_m])
	props_report["mirror_puzzle"] = mirror_ok

	# 11) Persistence round-trip check
	_game._save_progress()
	var fresh_save := SaveSystemScript.new()
	var loaded: Dictionary = fresh_save.load_state(SAVE_PATH)
	var q_loaded: Dictionary = loaded.get("quests", {})
	var persist_ok: bool = (
		fresh_save.secrets_found.size() == _game.save_sys.secrets_found.size()
		and (q_loaded.get("opened_chests", []) as Array).size() == _game.quest_mgr.opened_chests.size()
		and (q_loaded.get("broken_walls", []) as Array).size() == _game.quest_mgr.broken_walls.size()
		and (q_loaded.get("brazier_lit_ids", []) as Array).size() == _game.quest_mgr.brazier_lit_ids.size()
		and (q_loaded.get("aligned_mirrors", []) as Array).size() == _game.quest_mgr.aligned_mirrors.size()
		and int(q_loaded.get("well_tosses", 0)) == int(_game.quest_mgr.well_tosses)
	)
	if not persist_ok:
		_err("Explorer save/reload persistence check FAILED!")
	props_report["persistence_roundtrip"] = persist_ok

	_active_metrics["secrets_triggered"] = _game.save_sys.secrets_found.size()
	_active_metrics["extra"] = {
		"props": props_report,
		"gate_push_stuck_ticks": _gate_push_stuck_ticks,
	}
	_info("Explorer props: %s | Secrets triggered: %d / %d | nav_stuck=%d gate_push_stuck=%d" % [
		str(props_report),
		int(_active_metrics["secrets_triggered"]),
		int(_active_metrics["secrets_total"]),
		int(_active_metrics["stuck_ticks"]),
		_gate_push_stuck_ticks,
	])


func _test_locked_gate(gate_id: String, front_pos: Vector3, bypass_z: float, center_x: float) -> bool:
	_player.global_position = front_pos
	await _wait_frames(2)
	var gate_prop: Node = _find_interactable("gate_" + gate_id)
	if gate_prop == null:
		_err("Missing gate interactable gate_%s" % gate_id)
		return false
	_game._on_interacted_prop(gate_prop)
	if _game.quest_mgr.opened_gates.has(gate_id):
		_err("Gate '%s' opened WITHOUT required key!" % gate_id)
		return false

	# Center push test (intentional collision push -> tracked separately from nav stuck_ticks)
	await _walk_toward(Vector3(center_x, 1.0, bypass_z - 2.0), 1.0, 0.3, true)
	var center_blocked: bool = (_player.global_position.z > bypass_z)
	if not center_blocked:
		_err("Player walked straight through LOCKED gate '%s' (z=%.2f <= %.2f)" % [gate_id, _player.global_position.z, bypass_z])

	# Right flank bypass attempt
	_player.global_position = front_pos
	await _walk_toward(Vector3(center_x + 7.0, 1.0, front_pos.z), 0.9, 0.6, true)
	await _walk_toward(Vector3(center_x + 7.0, 1.0, bypass_z - 2.5), 1.2, 0.6, true)
	var right_blocked: bool = (_player.global_position.z > bypass_z)
	if not right_blocked:
		_err("Player bypassed LOCKED gate '%s' on RIGHT flank (pos=%s)" % [gate_id, str(_player.global_position)])

	# Left flank bypass attempt
	_player.global_position = front_pos
	await _walk_toward(Vector3(center_x - 7.0, 1.0, front_pos.z), 0.9, 0.6, true)
	await _walk_toward(Vector3(center_x - 7.0, 1.0, bypass_z - 2.5), 1.2, 0.6, true)
	var left_blocked: bool = (_player.global_position.z > bypass_z)
	if not left_blocked:
		_err("Player bypassed LOCKED gate '%s' on LEFT flank (pos=%s)" % [gate_id, str(_player.global_position)])

	return center_blocked and right_blocked and left_blocked


# ==================== PERSONA 4: BOSS RUSHER (Speed / balance tester) ====================
func _persona_boss_rusher() -> void:
	# 1) Measure average regular enemy TTK in courtyard (3 living enemies).
	_game._teleport_to_zone("courtyard")
	await _wait_real(0.25)
	var sample_enemies: Array[Node3D] = _find_living_enemies_in_zone("courtyard")
	var enemy_ttks: Array[float] = []
	for i in range(mini(3, sample_enemies.size())):
		var e: Node3D = sample_enemies[i]
		if e.is_dead:
			continue
		var t0: int = Time.get_ticks_msec()
		var hp_start: int = int(e.current_hp)
		var guard: float = 0.0
		while not e.is_dead and guard < 18.0:
			_player.global_position = e.global_position + Vector3(0.0, 0.0, 1.9)
			_face_toward(e.global_position)
			if float(_player._attack_cd_timer) <= 0.0:
				_player.perform_attack()
				_record_first_combat()
			if float(_player.skill_cooldowns.get("shield_bash", 0.0)) <= 0.0 and int(_player.current_mana) >= 15:
				_active_metrics["skill_uses"] = int(_active_metrics["skill_uses"]) + 1
				_player.cast_active_slot(0)
				_active_metrics["skill_hits"] = int(_active_metrics["skill_hits"]) + 1
			await _wait_real(0.06)
			guard += 0.06
		if e.is_dead:
			var ttk: float = float(Time.get_ticks_msec() - t0) / 1000.0
			enemy_ttks.append(snappedf(ttk, 0.02))
			_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + hp_start
	var avg_enemy_ttk: float = 0.0
	if not enemy_ttks.is_empty():
		for t in enemy_ttks:
			avg_enemy_ttk += t
		avg_enemy_ttk /= float(enemy_ttks.size())
	_info("Regular enemy TTKs: %s (avg=%.2fs)" % [str(enemy_ttks), avg_enemy_ttk])

	# 2) Live fight vs Crypt Warden (Phase 1 -> 2 -> Forgiving Death persistence -> Phase 3 -> Kill)
	_game._teleport_to_zone("sanctum")
	await _wait_real(0.25)
	_player.full_heal()
	var warden: Node3D = _game._active_boss
	var phases_seen: Array[int] = [1]
	var persisted_ok: bool = false
	var boss_ttk: float = -1.0
	if warden != null and not warden.is_dead:
		var w_hp_start: int = int(warden.current_hp)
		var bt0: int = Time.get_ticks_msec()
		var death_tested: bool = false
		var fight_elapsed: float = 0.0
		while not warden.is_dead and fight_elapsed < 120.0:
			if int(_player.current_hp) <= int(_player.max_hp * 0.45) and float(_player.potion_charges) >= 1.0:
				_player.use_potion()
				_active_metrics["potions_used"] = int(_active_metrics["potions_used"]) + 1
			_player.global_position = warden.global_position + Vector3(0.0, 0.0, 2.3)
			_face_toward(warden.global_position)
			if float(_player._attack_cd_timer) <= 0.0:
				_player.perform_attack()
			if float(_player.skill_cooldowns.get("cleave_arc", 0.0)) <= 0.0 and int(_player.current_mana) >= 12:
				_active_metrics["skill_uses"] = int(_active_metrics["skill_uses"]) + 1
				_player.cast_active_slot(1)
				_active_metrics["skill_hits"] = int(_active_metrics["skill_hits"]) + 1
			if not phases_seen.has(int(warden.boss_phase)):
				phases_seen.append(int(warden.boss_phase))
			# Test Forgiving mode boss HP persistence once Phase 2 is reached
			if not death_tested and int(warden.boss_phase) >= 2 and int(warden.current_hp) > 0:
				death_tested = true
				var hp_at_death: int = int(warden.current_hp)
				var dmg_taken_snapshot: int = int(_active_metrics["damage_taken"])
				_player.take_damage(9999, "The Crypt Warden")
				_active_metrics["damage_taken"] = dmg_taken_snapshot
				await _wait_real(0.25)
				var respawned_hub: bool = (String(_game.current_zone) == "sanctuary")
				var kept_hp: bool = (int(warden.current_hp) == hp_at_death)
				persisted_ok = respawned_hub and kept_hp
				if not persisted_ok:
					_err("Forgiving death failed: zone=%s boss_hp=%d (expected %d)" % [String(_game.current_zone), int(warden.current_hp), hp_at_death])
				_game._teleport_to_zone("sanctum")
				await _wait_real(0.15)
			await _wait_real(0.06)
			fight_elapsed += 0.06
		if warden.is_dead:
			boss_ttk = float(Time.get_ticks_msec() - bt0) / 1000.0
			_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + w_hp_start
		else:
			_err("Crypt Warden fight timed out after 120s (remaining HP %d/%d)" % [int(warden.current_hp), int(warden.max_hp)])
		await _collect_all_loot_orbs_in_zone("sanctum")
	else:
		_err("Crypt Warden missing or dead at start of boss_rusher!")

	_active_metrics["boss_ttk_sec"] = snappedf(boss_ttk, 0.02)
	_active_metrics["boss_hp_persisted_on_death"] = persisted_ok
	_info("Crypt Warden live TTK=%.2fs | phases=%s | forgiving_hp_persisted=%s" % [boss_ttk, str(phases_seen), str(persisted_ok)])
	if boss_ttk > 0.0 and boss_ttk < 25.0:
		_warn("Crypt Warden melted in %.2fs (< 25s target) — boss HP/armor likely too low" % boss_ttk)

	# 3) Check all 5 chapter bosses (existence, unique rigs, and analytical TTK math via DamagePipeline)
	var boss_defs: Array[Dictionary] = [
		{"node": _game._active_boss, "chapter": 1, "expected_lvl": 2},
		{"node": _game._active_boss_ch2, "chapter": 2, "expected_lvl": 4},
		{"node": _game._active_boss_ch3, "chapter": 3, "expected_lvl": 6},
		{"node": _game._active_boss_ch4, "chapter": 4, "expected_lvl": 8},
		{"node": _game._active_boss_ch5, "chapter": 5, "expected_lvl": 10},
	]
	var boss_table: Array[Dictionary] = []
	var rig_set: Dictionary = {}
	for bd in boss_defs:
		var bn: Node3D = bd["node"] as Node3D
		if bn == null:
			_err("Chapter %d boss node is null!" % int(bd["chapter"]))
			continue
		var rk: String = String(bn.rig_kind)
		rig_set[rk] = int(rig_set.get(rk, 0)) + 1
		var lvl: int = int(bd["expected_lvl"])
		var might_b: float = (12.0 + float(lvl - 1) * 3.0) * 0.025
		var hit_phys: Dictionary = DamagePipelineScript.calculate_hit(40.0, 0.0, 1.19, might_b, false, 0.0, "physical", float(bn.armor), {}, bool(bn.is_spectral), 0.0)
		var est_dps: float = float(hit_phys["final_damage"]) / 0.30
		var est_ttk: float = float(bn.max_hp) / maxf(1.0, est_dps)
		boss_table.append({
			"chapter": int(bd["chapter"]),
			"name": String(bn.enemy_name),
			"zone": String(bn.zone_id),
			"rig": rk,
			"max_hp": int(bn.max_hp),
			"armor": float(bn.armor),
			"atk_dmg": int(bn.attack_damage),
			"expected_lvl": lvl,
			"est_dps_no_crit": snappedf(est_dps, 0.1),
			"est_ttk_sec": snappedf(est_ttk, 0.1),
		})
	if rig_set.size() < 5:
		_warn("Expected 5 unique boss rigs, found %d: %s" % [rig_set.size(), str(rig_set)])

	# 4) XP / Gold economy curve across zones & levels 1..10
	var xp_curve: Array[Dictionary] = []
	var cum_xp: int = 0
	for lvl in range(1, 10):
		var need: int = DamagePipelineScript.xp_to_next_level(lvl)
		cum_xp += need
		xp_curve.append({"level": lvl, "xp_to_next": need, "cum_xp_for_next": cum_xp})
	var total_world_xp: int = 0
	var total_world_gold: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not String(e.enemy_uid).begins_with("boss_summon_"):
			total_world_xp += int(e.xp_reward)
			total_world_gold += int(e.gold_reward)
	_info("World total enemy XP=%d | Gold=%d | Lv10 needs cum_xp=%d" % [total_world_xp, total_world_gold, cum_xp])
	if total_world_xp < cum_xp:
		_warn("Full clear XP (%d) is below Lv.10 cumulative XP (%d); players may need resets/grinding" % [total_world_xp, cum_xp])

	# 5) NG+ / Heirloom scaling math check (NG+0..NG+3)
	var ng_scaling: Array[Dictionary] = []
	for ng in range(4):
		var hp_mult: float = 1.0 + float(ng) * 0.35
		var dmg_mult: float = 1.0 + float(ng) * 0.25
		var heirloom_bonus: float = float(ng) * 12.0
		var base_wpn: float = 40.0
		var eff_player_gain_pct: float = 100.0 * (heirloom_bonus / base_wpn)
		ng_scaling.append({
			"ng_plus": ng,
			"enemy_hp_mult": snappedf(hp_mult, 0.01),
			"enemy_dmg_mult": snappedf(dmg_mult, 0.01),
			"heirloom_flat_dmg": heirloom_bonus,
			"player_base_dmg_gain_pct": snappedf(eff_player_gain_pct, 0.1),
		})
	_info("NG+ scaling (NG+0..3): %s" % str(ng_scaling))

	_active_metrics["extra"] = {
		"regular_enemy_ttks_sec": enemy_ttks,
		"regular_enemy_avg_ttk_sec": snappedf(avg_enemy_ttk, 0.02),
		"boss_phases_seen": phases_seen,
		"boss_balance_table": boss_table,
		"xp_curve": xp_curve,
		"total_world_enemy_xp": total_world_xp,
		"total_world_enemy_gold": total_world_gold,
		"ng_plus_scaling": ng_scaling,
	}


# ==================== PERSONA 5: NOVICE (Cautious / clumsy player) ====================
func _persona_novice() -> void:
	# 1) Test Title Screen CONTINUE vs NEW GAME flow + class preview wipe check
	var title_results: Dictionary = {}
	_player.set_origin_class("vanguard")
	_player.level = 3
	_player.loot.gold = 450
	_player.multiclass.oath_shards = 3
	_player.multiclass.skill_points = 4
	_game._save_progress()

	# Check whether previewing another class on Title wipes saved progression
	var pre_shards: int = int(_player.multiclass.oath_shards)
	var pre_sp: int = int(_player.multiclass.skill_points)
	_player.preview_origin_class("nightstalker")
	var preview_safe: bool = (int(_player.multiclass.oath_shards) == pre_shards and int(_player.multiclass.skill_points) == pre_sp)
	if not preview_safe:
		_err("Title class preview WIPED multiclass progress! shards %d->%d SP %d->%d" % [pre_shards, int(_player.multiclass.oath_shards), pre_sp, int(_player.multiclass.skill_points)])
	_player.preview_origin_class("vanguard")
	title_results["preview_preserves_multiclass"] = preview_safe

	# Test CONTINUE flow
	_game._start_game(true)
	await _wait_frames(2)
	var cont_ok: bool = (int(_player.level) == 3 and int(_player.loot.gold) == 450)
	if not cont_ok:
		_err("CONTINUE flow did not retain level/gold (Lv.%d, %dg)" % [int(_player.level), int(_player.loot.gold)])
	title_results["continue_retains_state"] = cont_ok

	# Test NEW GAME flow resets cleanly
	_game._title_selected_class = "vanguard"
	_game._start_game(false)
	await _wait_frames(2)
	var new_ok: bool = (int(_player.level) == 1 and int(_player.loot.gold) == 200 and _game.save_sys.secrets_found.is_empty() and _game.quest_mgr.keys.is_empty())
	if not new_ok:
		_err("NEW GAME flow did not cleanly reset state (Lv.%d, %dg, secrets=%d)" % [int(_player.level), int(_player.loot.gold), _game.save_sys.secrets_found.size()])
	title_results["new_game_resets_cleanly"] = new_ok

	# 2) Time-to-first-combat & time-to-first-loot from courtyard spawn
	_game._teleport_to_zone("courtyard")
	await _wait_real(0.15)
	_persona_start_ms = Time.get_ticks_msec()
	_first_combat_recorded = false
	_first_loot_recorded = false

	var enemies: Array[Node3D] = _find_living_enemies_in_zone("courtyard")
	if enemies.is_empty():
		_err("No living enemies in courtyard for novice")
		return
	var first_e: Node3D = enemies[0]
	var first_e_hp_start: int = int(first_e.current_hp)
	await _walk_toward(first_e.global_position, 4.0, 2.4)
	_face_toward(first_e.global_position)
	_player.perform_attack()
	_record_first_combat()

	# Finish first enemy slowly to trigger first loot drop
	var guard: float = 0.0
	while not first_e.is_dead and guard < 12.0:
		if float(_player._attack_cd_timer) <= 0.0:
			_face_toward(first_e.global_position)
			_player.perform_attack()
		await _wait_real(0.28)
		guard += 0.28
	_active_metrics["damage_dealt"] = int(_active_metrics["damage_dealt"]) + maxi(0, first_e_hp_start - int(first_e.current_hp))
	if first_e.is_dead:
		var got_orbs: int = await _collect_all_loot_orbs_in_zone("courtyard")
		_active_metrics["loot_drops"] = int(_active_metrics["loot_drops"]) + got_orbs

	# 3) Delayed dodge reaction fairness test (250ms - 400ms after telegraph start)
	var delays_ms: Array[int] = [250, 300, 350, 400]
	var reaction_log: Array[Dictionary] = []
	enemies = _find_living_enemies_in_zone("courtyard")
	if not enemies.is_empty():
		var foe: Node3D = enemies[0]
		_player.full_heal()
		for delay_ms in delays_ms:
			if foe.is_dead:
				break
			_player.global_position = foe.global_position + Vector3(0.0, 0.0, 1.9)
			_face_toward(foe.global_position)
			var pre_dodged: int = int(_active_metrics["telegraphed_hits_dodged"])
			var windup_dur: float = float(foe.attack_windup)
			var waited: float = 0.0
			var saw_windup: bool = false
			while waited < 4.0 and not foe.is_dead:
				if String(foe._state) == "windup" and float(foe._state_timer) >= windup_dur * 0.85:
					saw_windup = true
					break
				await get_tree().physics_frame
				waited += get_physics_process_delta_time()
			if not saw_windup:
				continue
			var pre_hp: int = int(_player.current_hp)
			if windup_dur < 0.35:
				_active_metrics["unavoidable_hits"] = int(_active_metrics["unavoidable_hits"]) + 1
			await _wait_real(float(delay_ms) / 1000.0)
			var hp_before_dodge: int = int(_player.current_hp)
			if hp_before_dodge < pre_hp:
				# Hit landed BEFORE novice could even press dodge!
				_active_metrics["unavoidable_hits"] = int(_active_metrics["unavoidable_hits"]) + 1
				_active_metrics["telegraphed_hits_taken"] = int(_active_metrics["telegraphed_hits_taken"]) + 1
				reaction_log.append({"delay_ms": delay_ms, "windup_sec": windup_dur, "outcome": "unavoidable"})
			else:
				_player._start_dodge()
				await _wait_real(0.38)
				if int(_active_metrics["telegraphed_hits_dodged"]) > pre_dodged:
					reaction_log.append({"delay_ms": delay_ms, "windup_sec": windup_dur, "outcome": "dodged"})
				elif int(_player.current_hp) < pre_hp:
					_active_metrics["telegraphed_hits_taken"] = int(_active_metrics["telegraphed_hits_taken"]) + 1
					reaction_log.append({"delay_ms": delay_ms, "windup_sec": windup_dur, "outcome": "hit_taken"})
				else:
					reaction_log.append({"delay_ms": delay_ms, "windup_sec": windup_dur, "outcome": "whiffed_by_distance"})
			_player._dodge_cd_timer = 0.0
	else:
		_warn("No second courtyard enemy available for delayed dodge test")

	# 4) Modal pause safety test: [I] inventory, [C] skills, [M] map
	var modal_results: Dictionary = {}
	var all_modals_safe: bool = true
	enemies = _find_living_enemies_in_zone("courtyard")
	if not enemies.is_empty():
		_player.global_position = enemies[0].global_position + Vector3(0.0, 0.0, 1.5)
	for mname in ["inventory", "skills", "map"]:
		_player.full_heal()
		var hp_open: int = int(_player.current_hp)
		_game._toggle_modal(mname)
		var paused_on_open: bool = get_tree().paused
		await _wait_real(0.6)
		var hp_after: int = int(_player.current_hp)
		var safe_hp: bool = (hp_after == hp_open)
		_game._close_modal()
		var unpaused_on_close: bool = not get_tree().paused
		var m_ok: bool = paused_on_open and safe_hp and unpaused_on_close
		modal_results[mname] = {"paused": paused_on_open, "hp_safe": safe_hp, "unpaused_close": unpaused_on_close}
		if not m_ok:
			all_modals_safe = false
			_err("Modal '%s' pause safety FAILED: paused=%s hp_safe=%s unpaused=%s" % [mname, str(paused_on_open), str(safe_hp), str(unpaused_on_close)])
	_active_metrics["modal_pause_verified"] = all_modals_safe
	_info("Novice Title=%s | Modal pause safe=%s | Reaction tests=%s" % [str(title_results), str(all_modals_safe), str(reaction_log)])

	_active_metrics["extra"] = {
		"title_flow": title_results,
		"reaction_tests": reaction_log,
		"modal_pause": modal_results,
	}


# ==================== SUMMARY, VERDICT & JSON OUTPUT ====================
func _build_overall_summary() -> Dictionary:
	var total_errors: int = 0
	var total_warnings: int = 0
	var total_softlocks: int = 0
	var total_unavoidable: int = 0
	var gates_ok: bool = true
	var modal_ok: bool = true
	var wraith_ok: bool = true
	var boss_persist_ok: bool = true
	var caster_rel_pct: float = -1.0
	var tt_combat: float = -1.0
	var boss_ttk: float = -1.0

	for r in _all_results:
		total_errors += int(r["errors"])
		total_warnings += int(r["warnings"])
		total_softlocks += int(r["softlocks"])
		total_unavoidable += int(r["unavoidable_hits"])
		var p: String = String(r["persona"])
		if p == "explorer" and not bool(r["gates_blocked_properly"]):
			gates_ok = false
		if p == "novice":
			if not bool(r["modal_pause_verified"]):
				modal_ok = false
			tt_combat = float(r["time_to_first_combat"])
		if p == "brawler":
			if int(r["wraith_ethereal_dmg"]) <= int(r["wraith_phys_dmg"]):
				wraith_ok = false
		if p == "boss_rusher":
			if not bool(r["boss_hp_persisted_on_death"]):
				boss_persist_ok = false
			boss_ttk = float(r["boss_ttk_sec"])
		if p == "caster":
			caster_rel_pct = float(r["class_relevant_loot_pct"])

	var verdict: String = "HEALTHY"
	var verdict_reasons: Array[String] = []
	if _all_results.is_empty():
		verdict = "BROKEN"
		verdict_reasons.append("no personas completed")
	elif total_errors > 0 or total_softlocks > 0:
		verdict = "BROKEN"
		verdict_reasons.append("errors=%d, softlocks=%d" % [total_errors, total_softlocks])
	elif total_warnings > 0 or total_unavoidable > 0 or (caster_rel_pct >= 0.0 and caster_rel_pct < 35.0):
		verdict = "NEEDS_TUNING"
		if total_warnings > 0:
			verdict_reasons.append("warnings=%d" % total_warnings)
		if total_unavoidable > 0:
			verdict_reasons.append("unavoidable_hits=%d" % total_unavoidable)
		if caster_rel_pct >= 0.0 and caster_rel_pct < 35.0:
			verdict_reasons.append("caster_loot_rel=%.1f%%" % caster_rel_pct)
	else:
		verdict_reasons.append("all persona checks passed cleanly")

	return {
		"timestamp_unix": int(Time.get_unix_time_from_system()),
		"godot_version": String(Engine.get_version_info().get("string", "unknown")),
		"verdict": verdict,
		"verdict_reasons": verdict_reasons,
		"total_errors": total_errors,
		"total_warnings": total_warnings,
		"total_softlocks": total_softlocks,
		"total_unavoidable_hits": total_unavoidable,
		"gates_blocked_properly": gates_ok,
		"modal_pause_verified": modal_ok,
		"wraith_ethereal_advantage": wraith_ok,
		"boss_hp_persisted_on_death": boss_persist_ok,
		"caster_loot_relevance_pct": caster_rel_pct,
		"novice_time_to_first_combat_sec": tt_combat,
		"boss_ttk_sec": boss_ttk,
		"personas": _all_results,
	}


func _print_summary_table(summary: Dictionary) -> void:
	print("\n=========================================================================================================")
	print(" PERSONA SUMMARY TABLE")
	print("---------------------------------------------------------------------------------------------------------")
	print(" %-12s | %-12s | %4s | %4s | %6s | %6s | %5s | %5s | %5s | %6s | %5s" % [
		"Persona", "Class", "Err", "Warn", "DmgOut", "DmgIn", "TT1C", "TT1L", "Combo", "LootR%", "FPS"
	])
	print("---------------------------------------------------------------------------------------------------------")
	for r in _all_results:
		var tt1c: String = ("%.2fs" % float(r["time_to_first_combat"])) if float(r["time_to_first_combat"]) >= 0.0 else "n/a"
		var tt1l: String = ("%.2fs" % float(r["time_to_first_loot"])) if float(r["time_to_first_loot"]) >= 0.0 else "n/a"
		var lrel: String = ("%.1f%%" % float(r["class_relevant_loot_pct"])) if int(r["loot_drops"]) > 0 and String(r["persona"]) == "caster" else "n/a"
		print(" %-12s | %-12s | %4d | %4d | %6d | %6d | %5s | %5s | %5d | %6s | %5.1f" % [
			String(r["persona"]),
			String(r["origin_class"]),
			int(r["errors"]),
			int(r["warnings"]),
			int(r["damage_dealt"]),
			int(r["damage_taken"]),
			tt1c,
			tt1l,
			int(r["combo_max"]),
			lrel,
			float(r["fps_avg"]),
		])
	print("---------------------------------------------------------------------------------------------------------")
	print(" VERDICT: %s  (%s)" % [String(summary["verdict"]), ", ".join(PackedStringArray(summary["verdict_reasons"]))])
	print(" Total Errors: %d | Warnings: %d | Softlocks: %d | Unavoidable Hits: %d" % [
		int(summary["total_errors"]),
		int(summary["total_warnings"]),
		int(summary["total_softlocks"]),
		int(summary["total_unavoidable_hits"]),
	])
	print(" Metrics JSON -> %s" % ProjectSettings.globalize_path(METRICS_USER_PATH))
	print(" Repo Copy    -> %s" % ProjectSettings.globalize_path(METRICS_REPO_PATH))
	print("=========================================================================================================\n")


func _write_metrics_json(summary: Dictionary) -> void:
	var json_str: String = JSON.stringify(summary, "\t")
	var uf := FileAccess.open(METRICS_USER_PATH, FileAccess.WRITE)
	if uf:
		uf.store_string(json_str)
		uf.close()
	else:
		push_warning("[VP] Failed to write %s" % METRICS_USER_PATH)

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(METRICS_REPO_DIR))
	var rf := FileAccess.open(METRICS_REPO_PATH, FileAccess.WRITE)
	if rf:
		rf.store_string(json_str)
		rf.close()
	else:
		push_warning("[VP] Failed to write %s" % METRICS_REPO_PATH)
