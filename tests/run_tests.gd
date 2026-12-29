extends SceneTree

## Zero-dependency headless unit test suite for Ashen-Oath core systems.
## Run: godot_console.exe --headless --path . -s res://tests/run_tests.gd

const DamagePipelineScript := preload("res://scripts/combat/damage_pipeline.gd")
const StatsComponentScript := preload("res://scripts/character/stats_component.gd")
const MultiClassScript := preload("res://scripts/character/multi_class_manager.gd")
const LootSystemScript := preload("res://scripts/loot/loot_system.gd")
const SaveSystemScript := preload("res://scripts/core/save_system.gd")
const QuestManagerScript := preload("res://scripts/narrative/quest_manager.gd")
const StoryDataScript := preload("res://scripts/narrative/story_data.gd")
const GazeStatueScript := preload("res://scripts/world/props/gaze_statue.gd")
const DifficultyConfigScript := preload("res://scripts/core/difficulty_config.gd")
const SettingsManagerScript := preload("res://scripts/core/settings_manager.gd")
const InputAdapterScript := preload("res://scripts/character/input_adapter.gd")
const EnemyAIScript := preload("res://scripts/ai/enemy_ai.gd")
const MinimapScript := preload("res://scripts/ui/minimap.gd")

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("== Ashen-Oath Headless Unit Tests ==")
	_test_physical_damage_and_armor()
	_test_ethereal_vs_spectral_wraith()
	_test_psychic_bypasses_armor()
	_test_crit_and_life_drain()
	_test_xp_curve()
	_test_stats_component_order_and_removal()
	_test_multiclass_unlock_invest_and_respec()
	_test_loot_gems_and_full_resale()
	_test_save_secrets_and_enemy_persistence()
	_test_quests_lore_and_reactive_dialogue()
	_test_loot_upgrades_and_affixes()
	_test_ch2_trees_and_gaze_statue()
	_test_full_8_trees_endings_and_heirloom()
	_test_three_color_rarity_and_migration()
	_test_ten_slots_sets_lock_and_salvage()
	_test_difficulty_oathbound_and_boss_phases()
	_test_retire_gate_and_shatter_persistence()
	_test_input_adapter_cone_buffer_and_sticks()
	_test_settings_manager_persistence()
	_test_minimap_fog_of_war()

	print("Results: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _assert_eq(actual, expected, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		printerr("  [FAIL] %s: expected %s, got %s" % [label, str(expected), str(actual)])


func _assert_approx(actual: float, expected: float, eps: float, label: String) -> void:
	if absf(actual - expected) <= eps:
		_passed += 1
		print("  [PASS] %s" % label)
	else:
		_failed += 1
		printerr("  [FAIL] %s: expected %.4f, got %.4f" % [label, expected, actual])


func _test_physical_damage_and_armor() -> void:
	var hit: Dictionary = DamagePipelineScript.calculate_hit(
		50.0, 0.0, 1.0, 0.0, false, 0.0, "physical", 100.0
	)
	_assert_eq(hit["final_damage"], 25, "Physical 50 vs 100 armor mitigates to 25")
	_assert_eq(hit["is_resisted"], false, "Standard physical hit is not flagged resisted")


func _test_ethereal_vs_spectral_wraith() -> void:
	var phys_hit: Dictionary = DamagePipelineScript.calculate_hit(
		50.0, 0.0, 1.0, 0.0, false, 0.0, "physical", 0.0, {}, true
	)
	var eth_hit: Dictionary = DamagePipelineScript.calculate_hit(
		50.0, 0.0, 1.0, 0.0, false, 0.0, "ethereal", 0.0, {}, true
	)
	_assert_eq(phys_hit["final_damage"], 10, "Physical vs spectral Wraith reduced to 0.20x (10)")
	_assert_eq(phys_hit["is_resisted"], true, "Physical vs spectral Wraith flagged resisted")
	_assert_eq(eth_hit["final_damage"], 63, "Ethereal vs spectral Wraith boosted to 1.25x (63)")
	_assert_eq(eth_hit["is_effective"], true, "Ethereal vs spectral Wraith flagged effective")


func _test_psychic_bypasses_armor() -> void:
	var hit: Dictionary = DamagePipelineScript.calculate_hit(
		40.0, 0.0, 1.0, 0.0, false, 0.0, "psychic", 500.0, {}, true
	)
	_assert_eq(hit["final_damage"], 40, "Psychic damage bypasses armor even on spectral target")


func _test_crit_and_life_drain() -> void:
	var hit: Dictionary = DamagePipelineScript.calculate_hit(
		100.0, 0.0, 1.0, 0.0, true, 0.5, "physical", 0.0, {}, false, 10.0
	)
	_assert_eq(hit["final_damage"], 200, "Crit with +0.5 bonus deals 2.0x damage")
	_assert_approx(hit["heal_on_hit"], 20.0, 0.001, "10% life drain heals 20 HP on 200 dmg hit")


func _test_xp_curve() -> void:
	_assert_eq(DamagePipelineScript.xp_to_next_level(1), 100, "L1->L2 requires 100 XP")
	_assert_eq(DamagePipelineScript.xp_to_next_level(10), 5623, "L10->L11 requires ~5623 XP")


func _test_stats_component_order_and_removal() -> void:
	var stats = StatsComponentScript.new()
	stats.set_base("might", 10.0)
	stats.add_modifier("ring_1", "might", "flat", 5.0)
	stats.add_modifier("passive_1", "might", "add_pct", 0.20)
	stats.add_modifier("buff_1", "might", "mult", 1.5)
	_assert_approx(stats.get_stat("might"), 27.0, 0.001, "Stats order: (10+5)*1.2*1.5 = 27.0")
	stats.remove_source("buff_1")
	_assert_approx(stats.get_stat("might"), 18.0, 0.001, "Removing buff_1 recomputes to 18.0")


func _test_multiclass_unlock_invest_and_respec() -> void:
	var mc = MultiClassScript.new()
	_assert_eq(mc.unlock_tree("voidweaver"), true, "Unlock secondary Voidweaver tree with 1 Oath Shard")
	_assert_eq(mc.invest_skill("rift_pulse"), true, "Invest cross-class skill Rift Pulse")
	_assert_eq(mc.active_bar.has("rift_pulse"), true, "Rift Pulse auto-equipped to active bar")
	var refunded: int = mc.respec()
	_assert_eq(refunded, 3, "Respec refunds all 3 invested points")
	_assert_eq(mc.active_bar[0], "", "Respec clears active bar")


func _test_loot_gems_and_full_resale() -> void:
	var loot = LootSystemScript.new()
	var item: Dictionary = loot.make_item("Test Ring", "ring", "epic", "physical", 10, 20, 2, 0, 150)
	loot.add_to_bag(item)
	_assert_eq(loot.socket_gem_in_item(item["uid"], "ruby"), true, "Socket Ruby into Epic Ring")
	_assert_eq(loot.gems.has("ruby"), false, "Ruby removed from loose gems when socketed")
	var extracted: int = loot.extract_gems_free(item["uid"])
	_assert_eq(extracted, 1, "Extract socketed gem for free")
	_assert_eq(loot.gems.has("ruby"), true, "Extracted Ruby returned to loose gems")
	var start_gold: int = loot.gold
	var sold: int = loot.sell_item_full_value(item["uid"])
	_assert_eq(sold, 150, "Full-value resale returns exact 150g")
	_assert_eq(loot.gold, start_gold + 150, "Gold updated by exact resale value")


func _test_save_secrets_and_enemy_persistence() -> void:
	var save = SaveSystemScript.new()
	_assert_eq(save.mark_secret_found("courtyard", "relic_sword"), true, "First secret claim succeeds")
	_assert_eq(save.mark_secret_found("courtyard", "relic_sword"), false, "Second secret claim blocked (idempotent)")
	_assert_eq(save.count_secrets_in_zone("courtyard"), 1, "Secret count in courtyard is 1")
	save.record_enemy_hp("ch1_boss_warden", 210)
	_assert_eq(save.get_enemy_hp("ch1_boss_warden", 480), 210, "Enemy HP persistence remembers 210/480")

	var test_path := "user://test_ashen_oath_save.json"
	_assert_eq(save.save_state({"level": 5}, test_path), true, "Save JSON writes cleanly")
	var save2 = SaveSystemScript.new()
	var loaded: Dictionary = save2.load_state(test_path)
	_assert_eq(int(loaded.get("level", 0)), 5, "Loaded save restores level 5")
	_assert_eq(save2.get_enemy_hp("ch1_boss_warden", 480), 210, "Loaded save restores persisted boss HP 210")
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	if FileAccess.file_exists(test_path + ".bak"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + ".bak"))


func _test_quests_lore_and_reactive_dialogue() -> void:
	var qm = QuestManagerScript.new()
	_assert_eq(qm.add_key("chapel_key"), true, "Add Chapel Key succeeds")
	_assert_eq(qm.add_key("chapel_key"), false, "Duplicate Chapel Key ignored")
	_assert_eq(qm.unlock_lore("lore_01_dimming"), true, "Unlock Lore entry succeeds")
	_assert_eq(qm.unlock_lore("lore_01_dimming"), false, "Duplicate Lore entry ignored")
	_assert_eq(qm.light_brazier("west"), 1, "First brazier lights (1/2)")
	_assert_eq(qm.light_brazier("east"), 2, "Second brazier lights (2/2)")
	qm.record_death("The Crypt Warden")
	_assert_eq(qm.death_count, 1, "Death count incremented")

	var bram_death: Dictionary = StoryDataScript.get_npc_dialogue("bram", {"deaths": 1, "last_killer": "The Crypt Warden"})
	_assert_eq(String(bram_death["text"]).contains("The Crypt Warden"), true, "Bram reacts directly to last killer")
	var bram_win: Dictionary = StoryDataScript.get_npc_dialogue("bram", {"boss_slain": true})
	_assert_eq(String(bram_win["text"]).contains("Crypt Warden"), true, "Bram reacts to boss victory")

	var raw := qm.to_dict()
	var qm2 = QuestManagerScript.new()
	qm2.from_dict(raw)
	_assert_eq(qm2.has_key("chapel_key"), true, "QuestManager round-trips keys")
	_assert_eq(qm2.brazier_lit_ids.size(), 2, "QuestManager round-trips lit braziers")


func _test_loot_upgrades_and_affixes() -> void:
	var loot = LootSystemScript.new()
	loot.gold = 300
	var item: Dictionary = loot.make_item("Test Mail", "chest", "rare", "physical", 5, 30, 1, 0, 100)
	item["upgrade_lvl"] = 0
	item["affix"] = "executioner"
	loot.add_to_bag(item)
	_assert_eq(loot.upgrade_item(item["uid"]), true, "Upgrade chest +0 -> +1 for 50g")
	_assert_eq(int(item["upgrade_lvl"]), 1, "Upgrade level is 1")
	_assert_eq(int(item["gold_value"]), 150, "Resale value preserves 100% including upgrade cost")
	_assert_eq(loot.gold, 250, "Gold deducted accurately by 50g")
	loot.equip_armor_from_bag(item["uid"])
	_assert_eq(loot.has_affix("executioner"), true, "Equipped gear activates Executioner affix")


func _test_ch2_trees_and_gaze_statue() -> void:
	var mc = MultiClassScript.new()
	mc.oath_shards = 2
	_assert_eq(mc.unlock_tree("gravekeeper"), true, "Unlock Gravekeeper (Necromancer) tree")
	_assert_eq(mc.unlock_tree("dawnbreaker"), true, "Unlock Dawnbreaker (Valkyrie) tree")
	_assert_eq(mc.invest_skill("raise_thrall"), true, "Invest Raise Thrall active skill")
	_assert_eq(mc.active_bar.has("raise_thrall"), true, "Raise Thrall equipped to active bar")

	# Player at origin facing +Z (yaw=0): statue at +Z is watched, statue at -Z is NOT watched!
	_assert_eq(GazeStatueScript.is_player_looking_at(Vector3.ZERO, 0.0, Vector3(0, 0, 5)), true, "Weeping Statue in front of player is frozen")
	_assert_eq(GazeStatueScript.is_player_looking_at(Vector3.ZERO, 0.0, Vector3(0, 0, -5)), false, "Weeping Statue behind player creeps closer")


func _test_full_8_trees_endings_and_heirloom() -> void:
	_assert_eq(MultiClassScript.TREES.size(), 8, "All 8 original archetypes available")
	var mc = MultiClassScript.new()
	mc.oath_shards = 2
	_assert_eq(mc.unlock_tree("duelist"), true, "Unlock Duelist (Swashbuckler) tree")
	_assert_eq(mc.unlock_tree("zephyrblade"), true, "Unlock Zephyrblade (Swiftblade) tree")
	_assert_eq(mc.invest_skill("gale_dash"), true, "Invest Gale Dash psychic skill")

	_assert_eq(StoryDataScript.LORE_ENTRIES.size(), 13, "Full 13-entry Story Codex authored")
	_assert_eq(StoryDataScript.LORE_ENTRIES.has("lore_12_ending_reforge"), true, "Reforge Mercy ending present")
	_assert_eq(StoryDataScript.LORE_ENTRIES.has("lore_13_ending_shatter"), true, "Shatter Ruin ending present")

	var qm = QuestManagerScript.new()
	qm.retire_hero("Rowan", "vanguard", 18)
	_assert_eq(qm.retired_heroes.size(), 1, "Retired hero inscribed in Memorial")
	_assert_eq(qm.ng_plus_level, 1, "NG+ Dawn Ascent incremented to 1")
	_assert_approx(qm.heirloom_bonus_dmg, 12.0, 0.001, "Heirloom bonus dmg passed on (+12)")


func _test_three_color_rarity_and_migration() -> void:
	_assert_eq(LootSystemScript.RARITY_ORDER.size(), 3, "Strictly 3 rarity tiers (no grey Common)")
	_assert_eq(LootSystemScript.normalize_rarity("common"), "magic", "Legacy common migrates to Blue magic")
	_assert_eq(LootSystemScript.normalize_rarity("rare"), "magic", "Legacy rare migrates to Blue magic")
	_assert_eq(LootSystemScript.normalize_rarity("epic"), "unique", "Legacy epic migrates to Gold unique")
	_assert_eq(LootSystemScript.normalize_rarity("mythic"), "unique", "Legacy mythic migrates to Gold unique")
	_assert_eq(LootSystemScript.normalize_rarity("set"), "set", "Set remains Green set")

	var loot = LootSystemScript.new()
	var bad_found := false
	for _i in range(40):
		var it: Dictionary = loot.generate_loot(5)
		if not (String(it["rarity"]) in ["magic", "unique", "set"]):
			bad_found = true
	_assert_eq(bad_found, false, "All 40 random drops strictly in [magic, unique, set]")


func _test_ten_slots_sets_lock_and_salvage() -> void:
	var loot = LootSystemScript.new()
	loot.create_starter_items()
	_assert_eq(LootSystemScript.EQUIP_SLOTS.size(), 10, "10 equipment slots (Weapon A/B, Offhand, 7 armor/jewelry)")
	var w: Dictionary = loot.make_item("Storm Blade", "weapon", "unique", "psychic", 14, 10, 2, 65.0, 200)
	w["affix"] = "frost_step"
	loot.add_to_bag(w)
	loot.equip_item_from_bag(w["uid"], "weapon_b")
	_assert_eq(String(loot.equipped_armor["weapon_b"]["name"]), "Storm Blade", "Weapon equips into Weapon B from bag")
	_assert_eq(loot.has_affix("frost_step"), true, "has_affix() detects affixes on equipped weapons")

	var s1: Dictionary = loot.make_item("Sunbell Helm", "helm", "set", "physical", 5, 20, 1, 0.0, 100, "sunbell_vanguard")
	var s2: Dictionary = loot.make_item("Sunbell Boots", "boots", "set", "physical", 5, 20, 1, 0.0, 100, "sunbell_vanguard")
	loot.add_to_bag(s1)
	loot.add_to_bag(s2)
	loot.equip_item_from_bag(s1["uid"], "helm")
	loot.equip_item_from_bag(s2["uid"], "boots")
	var stats = StatsComponentScript.new()
	loot.apply_gear_to_stats(stats)
	_assert_eq(int(loot.get_active_set_counts().get("sunbell_vanguard", 0)), 2, "2pc Set counted accurately")
	_assert_eq(stats.get_stat("might") >= 20.0, true, "2pc Set bonus applied to StatsComponent")

	var blue_free: Dictionary = loot.make_item("Spare Ring", "ring", "magic", "physical", 2, 5, 0, 0.0, 40)
	var blue_lock: Dictionary = loot.make_item("Locked Ring", "ring", "magic", "physical", 4, 8, 0, 0.0, 50)
	loot.add_to_bag(blue_free)
	loot.add_to_bag(blue_lock)
	loot.toggle_lock(blue_lock["uid"])
	_assert_eq(loot.sell_item_full_value(blue_lock["uid"]), 0, "Locked item cannot be sold")
	var salv: Dictionary = loot.bulk_salvage_blue_unlocked()
	_assert_eq(int(salv["count"]) >= 1, true, "Bulk salvage sells unlocked Blue items")
	var still_has_locked := false
	for it in loot.inventory:
		if int(it["uid"]) == int(blue_lock["uid"]):
			still_has_locked = true
	_assert_eq(still_has_locked, true, "Bulk salvage preserves locked Blue items")

	_assert_eq(loot.socket_gem_in_item(s1["uid"], "ruby"), true, "Socket Ruby into set helm")
	var ext_all: int = loot.extract_all_gems_free()
	_assert_eq(ext_all >= 1, true, "Free Extract All returns socketed gems")


func _test_difficulty_oathbound_and_boss_phases() -> void:
	var easy := DifficultyConfigScript.get_def("easy", false)
	var hard := DifficultyConfigScript.get_def("hard", false)
	_assert_approx(float(easy["enemy_hp_mult"]), 0.70, 0.001, "Easy enemy HP is 0.70x")
	_assert_approx(float(hard["windup_mult"]), 0.88, 0.001, "Hard windup is 0.88x")
	_assert_eq(DifficultyConfigScript.get_boss_hp_after_death(1000, 500, "medium", false), 500, "Medium boss 0% death regen")
	_assert_eq(DifficultyConfigScript.get_boss_hp_after_death(1000, 500, "hard", false), 600, "Hard boss 10% death regen")
	_assert_eq(DifficultyConfigScript.get_boss_hp_after_death(1000, 500, "hard", true), 1000, "Oathbound resets boss to 100%")

	var ai = EnemyAIScript.new()
	ai.is_boss = true
	_assert_eq(ai.compute_boss_phase_for_hp(550, 1000), 2, "Boss at 55% HP restores Phase 2")
	_assert_eq(ai.compute_boss_phase_for_hp(220, 1000), 3, "Boss at 22% HP restores Phase 3")
	ai.free()


func _test_retire_gate_and_shatter_persistence() -> void:
	var qm = QuestManagerScript.new()
	_assert_eq(qm.can_retire(3), false, "Cannot retire at Lv.3 before Ch.1 boss")
	_assert_eq(qm.can_retire(8), true, "Can retire at Lv.8+")
	qm.boss_ch1_slain = true
	_assert_eq(qm.can_retire(4), true, "Can retire after Ch.1 boss clear")
	qm.shatter_bonus_dmg = 15.0
	var qm2 = QuestManagerScript.new()
	qm2.from_dict(qm.to_dict())
	_assert_approx(qm2.shatter_bonus_dmg, 15.0, 0.001, "Shatter +15 Psychic bonus persists in save")


func _test_input_adapter_cone_buffer_and_sticks() -> void:
	var ia = InputAdapterScript.new()
	ia.buffer_action("dodge", 0.12)
	_assert_eq(ia.has_buffered("dodge"), true, "120ms buffer stores dodge")
	ia.tick(0.08)
	_assert_eq(ia.has_buffered("dodge"), true, "Buffer active at 80ms")
	ia.tick(0.06)
	_assert_eq(ia.has_buffered("dodge"), false, "Buffer expires after 120ms")

	ia.set_mode("dual_stick")
	ia.touch_aim = Vector2(0.10, 0.05)
	_assert_eq(ia.is_dual_stick_firing(), false, "Dual-Stick ignores tiny noise inside deadzone")
	ia.touch_aim = Vector2(0.80, 0.0)
	_assert_eq(ia.is_dual_stick_firing(), true, "Dual-Stick fires past deadzone")

	var cands: Array[Vector3] = [Vector3(0, 0, -4.0), Vector3(4.0, 0, 1.0), Vector3(0.5, 0, 3.8)]
	_assert_eq(InputAdapterScript.pick_arcade_cone_target_index(Vector3.ZERO, 0.0, cands, 5.5, 30.0), 2, "Arcade ~30deg soft cone selects forward enemy only")
	var behind: Array[Vector3] = [Vector3(0, 0, -3.0)]
	_assert_eq(InputAdapterScript.pick_arcade_cone_target_index(Vector3.ZERO, 0.0, behind, 5.5, 30.0), -1, "Arcade cone never locks behind player")


func _test_settings_manager_persistence() -> void:
	var sm = SettingsManagerScript.new()
	sm.set_val("camera_projection", "orthographic")
	sm.set_val("camera_zoom_enabled", false)
	sm.set_val("occlusion_mode", "cutaway")
	sm.set_val("difficulty", "hard")
	sm.set_val("oathbound", true)
	var path := "user://test_settings.json"
	_assert_eq(sm.save_to_disk(path), true, "Settings JSON saves cleanly")
	var sm2 = SettingsManagerScript.new()
	_assert_eq(sm2.load_from_disk(path), true, "Settings JSON loads cleanly")
	_assert_eq(sm2.get_val("camera_projection"), "orthographic", "Orthographic preference persisted")
	_assert_eq(bool(sm2.get_val("camera_zoom_enabled")), false, "Zoom lock preference persisted")
	_assert_eq(sm2.get_val("occlusion_mode"), "cutaway", "Occlusion mode persisted")
	_assert_eq(sm2.get_val("difficulty"), "hard", "Difficulty persisted")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_minimap_fog_of_war() -> void:
	var save = SaveSystemScript.new()
	var mm = MinimapScript.new()
	mm.zone_id = "courtyard"
	mm.zone_center = Vector3.ZERO
	mm.zone_half_size = Vector2(30, 30)
	mm.player_pos = Vector3.ZERO
	_assert_eq(mm.reveal_around_player(save, 1), true, "Minimap reveals fog-of-war cells around player")
	_assert_eq(save.get_explored_cells("courtyard").size(), 9, "Radius-1 reveal marks 3x3=9 cells")
	_assert_eq(mm.reveal_around_player(save, 1), false, "Re-revealing same cells is idempotent")
	mm.free()
