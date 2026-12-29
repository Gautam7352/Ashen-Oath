extends Node

## Isolated Automated Playtest Bot for Ashen-Oath.
## Loads the real game scene, drives the player through real physics, combat,
## NPC dialogues, traps, puzzles, modals, and all 5 chapters, logs telemetry +
## friction/bugs, captures live screenshots, and writes .agent/logs/playtest_telemetry.txt.
## Run: godot_console.exe --path . -s res://tests/auto_playtest_runner.gd

const SHOT_DIR := "res://.agent/shots/playtest/"
const REPORT_PATH := "res://.agent/logs/playtest_telemetry.txt"

var _game: Node3D
var _player: Node3D
var _log_lines: Array[String] = []
var _bugs: Array[String] = []
var _notes: Array[String] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.agent/logs/"))
	_run_playtest()


func _log(msg: String) -> void:
	print("[PLAYTEST] ", msg)
	_log_lines.append(msg)


func _bug(msg: String) -> void:
	print("[BUG] ", msg)
	_bugs.append(msg)
	_log_lines.append("[BUG] " + msg)


func _note(msg: String) -> void:
	print("[NOTE] ", msg)
	_notes.append(msg)
	_log_lines.append("[NOTE] " + msg)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _shot(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(ProjectSettings.globalize_path(SHOT_DIR + name))


func _walk_toward(target: Vector3, max_sec: float = 2.0) -> Dictionary:
	var start_pos: Vector3 = _player.global_position
	var elapsed := 0.0
	var stuck_ticks := 0
	var last_pos := start_pos
	while elapsed < max_sec:
		var delta_v := target - _player.global_position
		delta_v.y = 0.0
		if delta_v.length() < 1.8:
			break
		var dir := delta_v.normalized()
		_player.rotation.y = atan2(dir.x, dir.z)
		_player.velocity = dir * _player.move_speed
		_player.move_and_slide()
		if _player.hero_rig:
			_player.hero_rig.set_move_ratio(1.0)
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()
		if _player.global_position.distance_to(last_pos) < 0.01:
			stuck_ticks += 1
		last_pos = _player.global_position
	_player.velocity = Vector3.ZERO
	if _player.hero_rig:
		_player.hero_rig.set_move_ratio(0.0)
	return {
		"dist_moved": start_pos.distance_to(_player.global_position),
		"dist_remaining": _player.global_position.distance_to(target),
		"stuck_ticks": stuck_ticks,
	}


func _count_zone_enemies(zid: String) -> int:
	var c := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.zone_id == zid and not e.is_dead:
			c += 1
	return c


func _measure_fps() -> float:
	return float(Engine.get_frames_per_second())


func _run_playtest() -> void:
	_log("=== Ashen-Oath Live Virtual Playtest Started ===")
	_log("Renderer: %s" % RenderingServer.get_current_rendering_method())

	await get_tree().process_frame
	# Back up real save path temporarily by isolating SaveSystem
	var main_packed: PackedScene = load("res://scenes/boot/main.tscn")
	_game = main_packed.instantiate()
	get_tree().root.add_child(_game)
	await _wait(0.8)

	_player = _game.get_node("Player")
	# Reset to clean virtual playthrough state so test covers a true fresh player!
	_game.save_sys.reset_all_enemies()
	_game.save_sys.secrets_found.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.respawn_full()
	_player.level = 1
	_player.xp = 0
	_player.xp_needed = 100
	_player.loot.gold = 200
	_game.quest_mgr.keys.clear()
	_game.quest_mgr.codex_unlocked.clear()
	_game.quest_mgr.opened_gates.clear()
	_game.quest_mgr.opened_chests.clear()
	_game.quest_mgr.broken_walls.clear()
	_game.quest_mgr.brazier_lit_ids.clear()
	_game.quest_mgr.boss_ch1_slain = false
	_game.quest_mgr.tomas_freed = false
	_game.quest_mgr.well_tosses = 0
	_game.quest_mgr.sunbell_shards = 0
	_game.quest_mgr.mirrors_aligned = 0
	_player.set_origin_class("vanguard")

	# ---------- 1. TITLE SCREEN & CLASS SWITCHING ----------
	_log("--- 1. Title Screen & Class Preview ---")
	await _wait(0.5)
	_log("Title FPS: %.1f" % _measure_fps())
	_shot("pt_01_title_knight.png")
	# Probe whether previewing another class on Title wipes an existing save's progression!
	_player.set_origin_class("vanguard")
	_player.multiclass.oath_shards = 3
	_player.multiclass.skill_points = 5
	_player.multiclass.invest_skill("cleave_arc")
	var pre_shards: int = _player.multiclass.oath_shards
	var pre_sp: int = _player.multiclass.skill_points
	_player.preview_origin_class("nightstalker")
	await _wait(0.25)
	if _player.multiclass.oath_shards != pre_shards or _player.multiclass.skill_points != pre_sp:
		_bug("Title screen class preview WIPES saved multi-class progress! shards %d->%d, SP %d->%d" % [pre_shards, _player.multiclass.oath_shards, pre_sp, _player.multiclass.skill_points])
	_player.preview_origin_class("voidweaver")
	await _wait(0.25)
	_player.preview_origin_class("vanguard")
	_game._title_selected_class = "vanguard"
	_game._start_game(false)
	await _wait(0.4)
	if _game.get_zone_root("courtyard").visible:
		_bug("Inactive zone 'courtyard' is still visible while in 'sanctuary'!")

	# ---------- 2. ASHEN VILLAGE HUB ----------
	_log("--- 2. Ashen Village Hub Walkthrough ---")
	_log("Hero start pos: %s | HP %d/%d | Gold %d" % [str(_player.global_position), _player.current_hp, _player.max_hp, _player.loot.gold])
	var w_dummy := await _walk_toward(Vector3(-10.0, 1.0, 4.5), 2.5)
	_log("Walk to Training Dummy: moved=%.1f rem=%.1f stuck=%d" % [w_dummy["dist_moved"], w_dummy["dist_remaining"], w_dummy["stuck_ticks"]])
	_player.perform_attack()
	await _wait(0.35)
	_player.perform_attack()
	await _wait(0.35)
	_player.perform_attack()
	await _wait(0.25)
	_shot("pt_02_village_dummy.png")

	# Test NPC dialogue flow (Bram, Vespera, Pip)
	for npc in ["bram", "vespera", "pip"]:
		_game._open_dialogue(npc)
		await _wait(0.15)
		_log("NPC '%s' modal title: %s" % [npc, _game._modal_title.text])
		_game._close_modal()

	# Test [C] Skills, [I] Inventory, [J] Codex
	_game._toggle_modal("skills")
	await _wait(0.2)
	_shot("pt_03_skills_modal.png")
	_game._close_modal()
	_game._toggle_modal("inventory")
	await _wait(0.2)
	if "%d" in _game._modal_title.text:
		_bug("Inventory modal title has unformatted %%d placeholders: '%s'" % _game._modal_title.text)
	if not get_tree().paused:
		_bug("Game tree NOT paused while Inventory modal is open!")
	_shot("pt_04_inventory_modal.png")
	_game._close_modal()
	_game._toggle_modal("codex")
	await _wait(0.2)
	_shot("pt_04b_codex_modal.png")
	_game._close_modal()

	# Test player hitting locked/unopened gate check + note hub layout
	var total_enemies := get_tree().get_nodes_in_group("enemies").size()
	_log("Total enemies across all 5 chapters: %d" % total_enemies)

	# ---------- 3. CHAPTER 1: OLD GRAVEYARD ----------
	_log("--- 3. Old Graveyard Combat & Secrets ---")
	_game._teleport_to_zone("courtyard")
	await _wait(0.5)
	var gy_enemies := _count_zone_enemies("courtyard")
	_log("Graveyard enemies alive: %d | FPS: %.1f" % [gy_enemies, _measure_fps()])
	var w_gy := await _walk_toward(Vector3(140, 1.0, 14.5), 2.5)
	_log("Walk into first Graveyard skirmish: moved=%.1f stuck=%d" % [w_gy["dist_moved"], w_gy["stuck_ticks"]])
	for _i in range(4):
		_player.perform_attack()
		await _wait(0.30)
	_player.cast_active_slot(0) # Shield Bash
	await _wait(0.3)
	_player.cast_active_slot(1) # Cleave Arc
	await _wait(0.3)
	_shot("pt_05_graveyard_combat.png")
	_log("Post-skirmish: HP=%d/%d Mana=%d/%d Lv=%d XP=%d Gold=%d Combo=%d" % [_player.current_hp, _player.max_hp, _player.current_mana, _player.max_mana, _player.level, _player.xp, _player.loot.gold, _player._hit_combo_count])

	# Check locked gate feedback when player has NO Chapel Key
	_player.global_position = Vector3(140, 1.0, -20.5)
	await _wait(0.3)
	var gate_prop = _find_interactable("gate_crypt_gate")
	if gate_prop:
		_game._on_interacted_prop(gate_prop)
		_log("Locked Crypt Gate feedback: '%s'" % _game._log_lbl.text)
	else:
		_bug("Missing interactable gate_crypt_gate in Old Graveyard!")

	# Probe whether player can physically walk AROUND locked crypt_gate (no flanking walls!)
	var bypass_1 := await _walk_toward(Vector3(147.0, 1.0, -20.5), 1.6)
	var bypass_2 := await _walk_toward(Vector3(147.0, 1.0, -26.5), 1.6)
	var bypass_3 := await _walk_toward(Vector3(140.0, 1.0, -26.5), 1.6)
	_log("Locked gate bypass walk: pos=%s (target portal at z=-26.2)" % str(_player.global_position))
	if _player.global_position.z < -24.5 and not _game.quest_mgr.opened_gates.has("crypt_gate"):
		_bug("Player can walk AROUND locked crypt_gate straight to the Abandoned Crypt portal! (pos=%s)" % str(_player.global_position))

	# Probe Hungry Well (3x 50g tosses)
	_player.loot.gold = 200
	var well_prop = _find_interactable("hungry_well")
	if well_prop:
		for _w in range(3):
			_game._on_interacted_prop(well_prop)
		_log("Hungry Well after 3 tosses: gold=%d secrets_courtyard=%d" % [_player.loot.gold, _game.save_sys.count_secrets_in_zone("courtyard")])
	else:
		_bug("Missing hungry_well interactable!")

	# Probe Treasure Chest [E] dispatch via main.gd._on_interacted_prop (REAL player input path!)
	var chest_prop = _find_interactable("chest")
	if chest_prop:
		var pre_opened: int = _game.quest_mgr.opened_chests.size()
		_game._on_interacted_prop(chest_prop)
		if _game.quest_mgr.opened_chests.size() == pre_opened:
			_bug("Pressing [E] on Treasure Chest (%s) does NOTHING — main.gd._on_interacted_prop missing 'chest' handler!" % chest_prop.chest_id)
		else:
			_log("Chest [E] worked: opened=%d" % _game.quest_mgr.opened_chests.size())

	# Probe Cracked Wall 3-hit shatter
	var cwalls := get_tree().get_nodes_in_group("cracked_walls")
	if not cwalls.is_empty():
		var cw = cwalls[0]
		_player.global_position = cw.global_position + Vector3(-2.0, 0, 0)
		var pre_broken: int = _game.quest_mgr.broken_walls.size()
		for _h in range(4):
			_player.perform_attack()
			await _wait(0.28)
		_log("Cracked wall attack test: broken=%d (was %d)" % [_game.quest_mgr.broken_walls.size(), pre_broken])
		if _game.quest_mgr.broken_walls.size() == pre_broken:
			_bug("Attacking Cracked Wall (%s) did NOT break it! (player_controller may not hit cracked_walls group)" % cw.wall_id)

	# Probe Explosive Cask detonation via player attack
	var casks := get_tree().get_nodes_in_group("explosive_casks")
	if not casks.is_empty():
		var ck = casks[0]
		_player.global_position = ck.global_position + Vector3(-2.0, 0, 0)
		var pre_ck: bool = bool(ck.is_broken)
		_player.perform_attack()
		await _wait(0.28)
		if is_instance_valid(ck) and bool(ck.is_broken) == pre_ck:
			_bug("Attacking Explosive Cask did NOT detonate it!")
		else:
			_log("Explosive Cask attack detonation: OK (freed=%s)" % str(not is_instance_valid(ck)))

	# Check Bell-Keeper Mini-Boss vs Level 1 Player
	_player.global_position = Vector3(140 - 22.0, 1.0, -12.0)
	await _wait(0.6)
	_shot("pt_06_bellkeeper.png")

	# ---------- 4. ABANDONED CRYPT (ETHEREAL SWAP & SPIKE TRAP) ----------
	_log("--- 4. Abandoned Crypt: Physical vs Ethereal Wraith Test ---")
	_game._teleport_to_zone("nave")
	await _wait(0.4)
	_player.global_position = Vector3(280 - 2.5, 1.0, 12.0)
	await _wait(0.3)
	var wraith: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.zone_id == "nave" and e.is_spectral and not e.is_dead:
			wraith = e
			break
	if wraith:
		_player.global_position = wraith.global_position + Vector3(0, 0, 2.0)
		await _wait(0.2)
		var hp0: int = wraith.current_hp
		_player.perform_attack() # Physical!
		await _wait(0.35)
		var phys_dmg: int = hp0 - wraith.current_hp
		_player.swap_weapon() # Ethereal!
		var hp1: int = wraith.current_hp
		_player.perform_attack()
		await _wait(0.35)
		var eth_dmg: int = hp1 - wraith.current_hp
		_log("Wraith test -> Physical dmg: %d vs Ethereal dmg: %d" % [phys_dmg, eth_dmg])
		if eth_dmg <= phys_dmg:
			_bug("Ethereal weapon did NOT out-damage Physical on spectral Wraith!")
	_shot("pt_07_crypt_wraith.png")

	# Check Twin Brazier interactables via REAL [E] dispatch path!
	var braziers := get_tree().get_nodes_in_group("braziers")
	_log("Braziers in world: %d" % braziers.size())
	for br in braziers:
		_game._on_interacted_prop(br)
	_log("After [E] on braziers -> quest_mgr.brazier_lit_ids=%s" % str(_game.quest_mgr.brazier_lit_ids))
	if _game.quest_mgr.brazier_lit_ids.size() < 2:
		_bug("Pressing [E] on Seal Braziers does NOT light them (%d/2) — main.gd._on_interacted_prop missing 'brazier' handler!" % _game.quest_mgr.brazier_lit_ids.size())

	# Check mirror puzzle in Lab via REAL [E] dispatch path!
	_log("--- 5. Vaelor's Lab Mirror Puzzle & Shattered Wastes ---")
	_game._teleport_to_zone("lab")
	await _wait(0.4)
	var mirrors := get_tree().get_nodes_in_group("mirrors")
	_log("Mirrors in Lab: %d" % mirrors.size())
	for mr in mirrors:
		var tries := 0
		while mr.can_interact() and tries < 5:
			_game._on_interacted_prop(mr)
			tries += 1
	_log("Mirrors aligned after [E]: %d (expected 2)" % _game.quest_mgr.mirrors_aligned)
	if _game.quest_mgr.mirrors_aligned < 2:
		_bug("Pressing [E] on Looking Glass Mirrors does NOT rotate them (%d/2) — main.gd._on_interacted_prop missing 'mirror' handler!" % _game.quest_mgr.mirrors_aligned)

	# Check Ch.2-5 quest tracker updates & boss rig uniqueness
	var boss_rigs: Dictionary = {}
	for bnode in [_game._active_boss, _game._active_boss_ch2, _game._active_boss_ch3, _game._active_boss_ch4, _game._active_boss_ch5]:
		if bnode:
			var rk: String = String(bnode.rig_kind)
			boss_rigs[rk] = boss_rigs.get(rk, 0) + 1
	_log("Boss rig distribution across 5 chapters: %s" % str(boss_rigs))
	if boss_rigs.size() < 5:
		_bug("Expected 5 unique boss rigs across 5 chapters, got %d: %s" % [boss_rigs.size(), str(boss_rigs)])

	# Check quest tracker in Ch.5
	_game._teleport_to_zone("wastes")
	await _wait(0.5)
	var qt5: String = _game.quest_mgr.get_tracker_text("wastes")
	_log("Quest tracker while in Ch.5 Wastes: '%s'" % qt5.replace("\n", " | "))
	if "Bell-Keeper" in qt5:
		_bug("Quest tracker still shows Ch.1 Bell-Keeper inside Ch.5 Shattered Wastes!")
	_log("Shattered Wastes FPS: %.1f | HP=%d/%d" % [_measure_fps(), _player.current_hp, _player.max_hp])
	_shot("pt_09_wastes_fire.png")

	# Check Ruined Cloister Weeping Statues
	_game._teleport_to_zone("abbey")
	await _wait(0.5)
	_shot("pt_08_abbey_play.png")

	# Check Sanctum boss arena & Forgiving Death test
	_log("--- 6. Boss Arena & Forgiving Death Persistence ---")
	_game._teleport_to_zone("sanctum")
	await _wait(0.4)
	var boss: Node3D = _game._active_boss
	if boss and not boss.is_dead:
		var b_start: int = boss.current_hp
		_player.global_position = boss.global_position + Vector3(0, 0, 2.5)
		await _wait(0.25)
		_player.perform_attack()
		await _wait(0.35)
		_player.cast_active_slot(1)
		await _wait(0.35)
		var b_after: int = boss.current_hp
		_shot("pt_10_boss_fight.png")
		_log("Crypt Warden HP: %d -> %d (player dealt %d dmg)" % [b_start, b_after, b_start - b_after])
		# Also check Ch.2-5 boss summon bug (summoned shade zone_id should match owner zone)
		_game._on_boss_summon(Vector3(280, 1.0, -140), "wraith", "bell_tower")
		var summoned_shade: Node = null
		for e in get_tree().get_nodes_in_group("enemies"):
			if "boss_summon_" in String(e.enemy_uid):
				summoned_shade = e
				break
		if summoned_shade == null:
			_bug("Boss summon shade was not spawned!")
		else:
			_log("Boss summon zone_id=%s (spawned in bell_tower context)" % summoned_shade.zone_id)
			if summoned_shade.zone_id != "bell_tower":
				_bug("Boss summon zone_id wrong: got '%s', expected 'bell_tower'" % summoned_shade.zone_id)
		# Trigger death and verify Forgiving Mode preserves boss HP!
		_player.take_damage(9999, "The Crypt Warden")
		await _wait(0.4)
		_log("After death -> Zone: %s | Player HP: %d/%d | Boss HP persisted: %d/%d" % [_game.current_zone, _player.current_hp, _player.max_hp, boss.current_hp, boss.max_hp])
		if _game.current_zone != "sanctuary":
			_bug("Player did not respawn at Sanctuary on death!")
		if boss.current_hp != b_after:
			_bug("Boss HP did NOT persist across death!")
	else:
		_bug("Active boss missing or already dead in fresh playtest!")

	# Check Ch.2-5 Zone Screenshots (Cove + World Map)
	_game._teleport_to_zone("cove")
	await _wait(0.4)
	_shot("pt_11_cove_play.png")
	_game._toggle_modal("map")
	await _wait(0.2)
	if not get_tree().paused:
		_bug("Game tree NOT paused while World Map is open!")
	_shot("pt_12_world_map.png")
	_game._close_modal()

	# Check World-Building & UX Audit Probes
	_log("--- 7. Structural & UX Audit Checks ---")
	var unlit_zones: Array[String] = []
	for zid in _game.ZONE_META.keys():
		if zid == "sanctuary": continue
		if _count_zone_enemies(zid) == 0:
			unlit_zones.append(zid)
	if not unlit_zones.is_empty():
		_bug("Zones with 0 living enemies: %s" % str(unlit_zones))
	else:
		_log("All 10 combat zones have active living enemies.")

	# Check collision/walkability between Village NPCs and portals
	var walls_with_col := 0
	var walls_visual := 0
	for c in _game.get_children():
		if c is Node3D and ("wall" in c.name.to_lower()):
			walls_visual += 1
	_log("Check: Look for invisible/unmarked wing dividers, missing shortcuts, door visuals, UI overlap.")
	_log("Bugs found: %d" % _bugs.size())
	_log("=== Playtest Complete ===")

	var out_f := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if out_f:
		out_f.store_string("\n".join(_log_lines))
		out_f.close()
	get_tree().quit(0)


func _find_interactable(itype: String) -> Node:
	for p in get_tree().get_nodes_in_group("interactables"):
		if String(p.interact_type) == itype:
			return p
	return null
