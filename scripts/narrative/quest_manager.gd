class_name QuestManager
extends RefCounted

## Tracks active quests, key inventory, Codex lore entries, death reactivity,
## Sunbell Shards, and companion rescue state. Serialized cleanly in SaveSystem.

signal state_changed()

var keys: Array[String] = [] # e.g., "chapel_key", "cage_key"
var codex_unlocked: Array[String] = [] # Lore entry IDs
var active_quests: Array[String] = ["main_ch1_clapper", "side_rescue_tomas"]
var completed_quests: Array[String] = []
var sunbell_shards: int = 0
var death_count: int = 0
var last_killer: String = ""
var boss_ch1_slain: bool = false
var tomas_freed: bool = false
var companion_enabled: bool = true
var well_tosses: int = 0
var brazier_lit_ids: Array[String] = []
var opened_gates: Array[String] = []
var opened_chests: Array[String] = []
var broken_walls: Array[String] = []
var cleared_shrines: Array[String] = []
var aligned_mirrors: Array[String] = []
var visited_zones: Array[String] = ["sanctuary", "courtyard", "swamp"]
var boss_ch2_slain: bool = false
var boss_ch3_slain: bool = false
var boss_ch4_slain: bool = false
var boss_ch5_slain: bool = false
var mirrors_aligned: int = 0
var ending_choice: String = "" # "", "reforge", "shatter"
var ng_plus_level: int = 0
var heirloom_bonus_dmg: float = 0.0
var shatter_bonus_dmg: float = 0.0
var retired_heroes: Array[Dictionary] = []
var minimap_fog: Dictionary = {} # zone_id -> Array[int] (16 rows x 16-bit mask)
var heirloom_weapons: Array[Dictionary] = []


func add_key(key_id: String) -> bool:
	if keys.has(key_id):
		return false
	keys.append(key_id)
	state_changed.emit()
	return true


func has_key(key_id: String) -> bool:
	return keys.has(key_id)


func unlock_lore(lore_id: String) -> bool:
	if codex_unlocked.has(lore_id):
		return false
	codex_unlocked.append(lore_id)
	state_changed.emit()
	return true


func complete_quest(quest_id: String) -> bool:
	if completed_quests.has(quest_id):
		return false
	active_quests.erase(quest_id)
	completed_quests.append(quest_id)
	state_changed.emit()
	return true


func record_death(killer_name: String) -> void:
	death_count += 1
	last_killer = killer_name
	state_changed.emit()


func light_brazier(brazier_id: String) -> int:
	if not brazier_lit_ids.has(brazier_id):
		brazier_lit_ids.append(brazier_id)
		state_changed.emit()
	return brazier_lit_ids.size()


func mark_id_once(arr: Array[String], id_val: String) -> bool:
	if arr.has(id_val):
		return false
	arr.append(id_val)
	state_changed.emit()
	return true


func mark_zone_visited(zone_id: String) -> void:
	if not visited_zones.has(zone_id):
		visited_zones.append(zone_id)
		state_changed.emit()


func get_tracker_text(current_zone: String = "") -> String:
	if boss_ch5_slain or ending_choice != "":
		return "Campaign Complete! (%s • NG+%d)" % [ending_choice.capitalize(), ng_plus_level]
	if current_zone in ["swamp", "abbey", "bell_tower"]:
		if boss_ch2_slain:
			return "Ch.2 Complete! Sail to Sunken Cove (Shards: %d/5)" % sunbell_shards
		if not has_key("abbey_key") and not opened_gates.has("abbey_gate"):
			return "• Ch.2: Defeat Swamp Hag (Abbey Key)\n• Shards: %d/5" % sunbell_shards
		if not opened_gates.has("abbey_gate"):
			return "• Ch.2: Unlock Blighted Abbey Gate\n• Shards: %d/5" % sunbell_shards
		return "• Ch.2: Cross Cloister & slay Brood Matriarch\n• Shards: %d/5" % sunbell_shards
	if current_zone == "cove":
		if boss_ch3_slain:
			return "Ch.3 Complete! Proceed to Vaelor's Lab (Shards: %d/5)" % sunbell_shards
		return "• Ch.3: Defeat Captain Dreadhollow\n• Shards: %d/5" % sunbell_shards
	if current_zone == "lab":
		if boss_ch4_slain:
			return "Ch.4 Complete! Enter Shattered Wastes (Shards: %d/5)" % sunbell_shards
		var m_txt := "• Puzzle: Align Mirrors (%d/2)" % mini(2, mirrors_aligned)
		return "• Ch.4: Confront Lord Malcor Vaelor\n%s" % m_txt
	if current_zone in ["wastes", "choir_core"]:
		return "• Ch.5: Cross Path of Fire & defeat Hollow Sovereign\n• Shards: %d/5" % sunbell_shards
	if boss_ch1_slain:
		if not boss_ch2_slain:
			return "• Next: Blighted Abbey & Mire (Ch.2)\n• Shards: %d/5" % sunbell_shards
		if not boss_ch3_slain:
			return "• Next: Sunken Cove (Ch.3)\n• Shards: %d/5" % sunbell_shards
		if not boss_ch4_slain:
			return "• Next: Vaelor's Lab (Ch.4)\n• Shards: %d/5" % sunbell_shards
		return "• Finale: Hollow Choir Core (Ch.5)\n• Shards: %d/5" % sunbell_shards
	var lines: Array[String] = []
	if not has_key("chapel_key") and not opened_gates.has("crypt_gate"):
		lines.append("• Main: Defeat Bell-Keeper (Chapel Key)")
	elif not opened_gates.has("crypt_gate"):
		lines.append("• Main: Unlock Abandoned Crypt Gate")
	elif brazier_lit_ids.size() < 2:
		lines.append("• Main: Light Twin Braziers (%d/2)" % brazier_lit_ids.size())
	else:
		lines.append("• Main: Slay The Crypt Warden")
	if not tomas_freed:
		if has_key("cage_key"):
			lines.append("• Side: Unlock Ser Tomas's Cage!")
		else:
			lines.append("• Side: Find Cage Key for Ser Tomas")
	return "\n".join(lines)


func to_dict() -> Dictionary:
	return {
		"keys": keys.duplicate(),
		"codex_unlocked": codex_unlocked.duplicate(),
		"active_quests": active_quests.duplicate(),
		"completed_quests": completed_quests.duplicate(),
		"sunbell_shards": sunbell_shards,
		"death_count": death_count,
		"last_killer": last_killer,
		"boss_ch1_slain": boss_ch1_slain,
		"tomas_freed": tomas_freed,
		"companion_enabled": companion_enabled,
		"well_tosses": well_tosses,
		"brazier_lit_ids": brazier_lit_ids.duplicate(),
		"opened_gates": opened_gates.duplicate(),
		"opened_chests": opened_chests.duplicate(),
		"broken_walls": broken_walls.duplicate(),
		"cleared_shrines": cleared_shrines.duplicate(),
		"aligned_mirrors": aligned_mirrors.duplicate(),
		"visited_zones": visited_zones.duplicate(),
		"boss_ch2_slain": boss_ch2_slain,
		"boss_ch3_slain": boss_ch3_slain,
		"boss_ch4_slain": boss_ch4_slain,
		"boss_ch5_slain": boss_ch5_slain,
		"mirrors_aligned": mirrors_aligned,
		"ending_choice": ending_choice,
		"ng_plus_level": ng_plus_level,
		"heirloom_bonus_dmg": heirloom_bonus_dmg,
		"shatter_bonus_dmg": shatter_bonus_dmg,
		"retired_heroes": retired_heroes.duplicate(true),
		"minimap_fog": minimap_fog.duplicate(true),
		"heirloom_weapons": heirloom_weapons.duplicate(true),
	}


func from_dict(d: Dictionary) -> void:
	keys.clear()
	for k in d.get("keys", []): keys.append(String(k))
	codex_unlocked.clear()
	for c in d.get("codex_unlocked", []): codex_unlocked.append(String(c))
	active_quests.clear()
	for q in d.get("active_quests", ["main_ch1_clapper", "side_rescue_tomas"]): active_quests.append(String(q))
	completed_quests.clear()
	for q in d.get("completed_quests", []): completed_quests.append(String(q))
	sunbell_shards = int(d.get("sunbell_shards", 0))
	death_count = int(d.get("death_count", 0))
	last_killer = String(d.get("last_killer", ""))
	boss_ch1_slain = bool(d.get("boss_ch1_slain", false))
	tomas_freed = bool(d.get("tomas_freed", false))
	companion_enabled = bool(d.get("companion_enabled", true))
	well_tosses = int(d.get("well_tosses", 0))
	brazier_lit_ids.clear()
	for b in d.get("brazier_lit_ids", []): brazier_lit_ids.append(String(b))
	opened_gates.clear()
	for g in d.get("opened_gates", []): opened_gates.append(String(g))
	opened_chests.clear()
	for c in d.get("opened_chests", []): opened_chests.append(String(c))
	broken_walls.clear()
	for w in d.get("broken_walls", []): broken_walls.append(String(w))
	cleared_shrines.clear()
	for s in d.get("cleared_shrines", []): cleared_shrines.append(String(s))
	aligned_mirrors.clear()
	for m in d.get("aligned_mirrors", []): aligned_mirrors.append(String(m))
	visited_zones.clear()
	for z in d.get("visited_zones", ["sanctuary", "courtyard", "swamp"]): visited_zones.append(String(z))
	if not visited_zones.has("sanctuary"): visited_zones.append("sanctuary")
	if not visited_zones.has("courtyard"): visited_zones.append("courtyard")
	boss_ch2_slain = bool(d.get("boss_ch2_slain", false))
	boss_ch3_slain = bool(d.get("boss_ch3_slain", false))
	boss_ch4_slain = bool(d.get("boss_ch4_slain", false))
	boss_ch5_slain = bool(d.get("boss_ch5_slain", false))
	# Ensure existing saves with defeated bosses automatically have subsequent chapters unlocked.
	if boss_ch1_slain and not visited_zones.has("swamp"): visited_zones.append("swamp")
	if boss_ch2_slain and not visited_zones.has("cove"): visited_zones.append("cove")
	if boss_ch3_slain and not visited_zones.has("lab"): visited_zones.append("lab")
	if boss_ch4_slain:
		if not visited_zones.has("wastes"): visited_zones.append("wastes")
		if not visited_zones.has("choir_core"): visited_zones.append("choir_core")
	mirrors_aligned = int(d.get("mirrors_aligned", 0))
	ending_choice = String(d.get("ending_choice", ""))
	ng_plus_level = int(d.get("ng_plus_level", 0))
	heirloom_bonus_dmg = float(d.get("heirloom_bonus_dmg", 0.0))
	shatter_bonus_dmg = float(d.get("shatter_bonus_dmg", 0.0))
	retired_heroes.clear()
	for rh in d.get("retired_heroes", []): retired_heroes.append(rh.duplicate(true))
	minimap_fog.clear()
	var saved_fog: Variant = d.get("minimap_fog", {})
	if saved_fog is Dictionary:
		for zid in saved_fog.keys():
			var row_arr: Array[int] = []
			for rv in saved_fog[zid]:
				row_arr.append(int(rv))
			minimap_fog[String(zid)] = row_arr
	heirloom_weapons.clear()
	for hw in d.get("heirloom_weapons", []): heirloom_weapons.append(hw.duplicate(true))
	state_changed.emit()


func unlock_next_zones_for_boss(boss_zone_id: String) -> Array[String]:
	var unlocked: Array[String] = []
	match boss_zone_id:
		"sanctum":
			for z in ["swamp"]:
				if not visited_zones.has(z):
					visited_zones.append(z)
					unlocked.append(z)
		"bell_tower":
			if not visited_zones.has("cove"):
				visited_zones.append("cove")
				unlocked.append("cove")
		"cove":
			if not visited_zones.has("lab"):
				visited_zones.append("lab")
				unlocked.append("lab")
		"lab":
			for z in ["wastes", "choir_core"]:
				if not visited_zones.has(z):
					visited_zones.append(z)
					unlocked.append(z)
	if not unlocked.is_empty():
		state_changed.emit()
	return unlocked


func can_retire(player_level: int) -> bool:
	return player_level >= 8 or boss_ch1_slain


func retire_hero(hero_name: String, arch: String, lvl: int) -> void:
	retired_heroes.append({"name": hero_name, "class": arch, "level": lvl})
	heirloom_bonus_dmg += 12.0
	ng_plus_level += 1
	state_changed.emit()
