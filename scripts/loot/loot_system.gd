class_name LootSystem
extends RefCounted

## Shadowborn-aligned Loot, Equipment & Economy System:
## - Strictly 3-color rarity (NO grey Common): Blue (magic), Yellow-Gold (unique), Green (set)
## - 10 equipment slots: weapon_a, weapon_b (both equippable from bag!), offhand,
##   helm, chest, gloves, boots, amulet, ring_1, ring_2
## - 3 curated armor/weapon Sets with real 2-piece & 4-piece bonuses
## - Lockable items, Bulk Salvage (unlocked Blue only), Gem Picker, Free Extract All,
##   100% full-value resale, +1..+5 upgrades, and KayKit 3D weapon model mapping.

const RARITY_ORDER: Array[String] = ["magic", "unique", "set"]
const RARITY_LABELS: Dictionary = {
	"magic": "Magic",
	"unique": "Unique",
	"set": "Set",
}
const RARITY_COLORS: Dictionary = {
	"magic": Color(0.30, 0.65, 1.00),   # #4DA6FF Blue
	"unique": Color(1.00, 0.82, 0.30),  # #FFD24D Yellow-Gold
	"set": Color(0.30, 0.85, 0.39),     # #4DD963 Green
}
const RARITY_MULT: Dictionary = {
	"magic": 1.25,
	"unique": 2.00,
	"set": 1.65,
}

const EQUIP_SLOTS: Array[String] = [
	"weapon_a", "weapon_b", "offhand",
	"helm", "chest", "gloves", "boots",
	"amulet", "ring_1", "ring_2",
]

const SLOT_LABELS: Dictionary = {
	"weapon_a": "Weapon A",
	"weapon_b": "Weapon B",
	"offhand": "Offhand",
	"helm": "Helm",
	"chest": "Chest",
	"gloves": "Gloves",
	"boots": "Boots",
	"amulet": "Amulet",
	"ring_1": "Ring 1",
	"ring_2": "Ring 2",
}

const GEM_DEFS: Dictionary = {
	"ruby": {"name": "Ruby", "stat": "might", "op": "flat", "value": 12.0, "color": Color(0.95, 0.25, 0.25), "desc": "+12 Might"},
	"sapphire": {"name": "Sapphire", "stat": "max_mana", "op": "flat", "value": 25.0, "color": Color(0.28, 0.58, 1.0), "desc": "+25 Max Mana"},
	"emerald": {"name": "Emerald", "stat": "life_drain_pct", "op": "flat", "value": 4.0, "color": Color(0.25, 0.90, 0.48), "desc": "+4% Life Drain"},
	"amethyst": {"name": "Amethyst", "stat": "crit_chance", "op": "flat", "value": 0.06, "color": Color(0.78, 0.35, 1.0), "desc": "+6% Crit"},
	"diamond": {"name": "Diamond", "stat": "max_hp", "op": "flat", "value": 40.0, "color": Color(0.88, 0.96, 1.0), "desc": "+40 Max HP"},
}

const AFFIX_DEFS: Dictionary = {
	"chain_spark": {"name": "Chain-Spark", "desc": "20% hit chance to zap nearby foe"},
	"frost_step": {"name": "Frost-Step", "desc": "Dodging chills nearby enemies"},
	"soul_reaper": {"name": "Soul-Reaper", "desc": "+20% dmg to spectral foes"},
	"executioner": {"name": "Executioner", "desc": "+35% dmg vs <30% HP foes"},
	"vampiric_edge": {"name": "Vampiric Edge", "desc": "+6% Life Drain"},
	"sunbell_grace": {"name": "Sunbell's Grace", "desc": "Takedowns restore +0.25 extra potion"},
}

const SET_DEFS: Dictionary = {
	"sunbell_vanguard": {
		"name": "Sunbell Vanguard",
		"bonus_2pc": {"desc": "+20 Might, +60 Max HP", "mods": [["might", "flat", 20.0], ["max_hp", "flat", 60.0]]},
		"bonus_4pc": {"desc": "+12% Crit, +15% Might", "mods": [["crit_chance", "flat", 0.12], ["might", "add_pct", 0.15]]},
	},
	"mire_stalker": {
		"name": "Mire Stalker",
		"bonus_2pc": {"desc": "+8% Crit, +5% Life Drain", "mods": [["crit_chance", "flat", 0.08], ["life_drain_pct", "flat", 5.0]]},
		"bonus_4pc": {"desc": "+30 Might, +40 Max Mana", "mods": [["might", "flat", 30.0], ["max_mana", "flat", 40.0]]},
	},
	"choir_weaver": {
		"name": "Choir Weaver",
		"bonus_2pc": {"desc": "+45 Max Mana, +15 Might", "mods": [["max_mana", "flat", 45.0], ["might", "flat", 15.0]]},
		"bonus_4pc": {"desc": "+120 Max HP, +10% Crit", "mods": [["max_hp", "flat", 120.0], ["crit_chance", "flat", 0.10]]},
	},
}

## Maps weapon archetypes to verified CC0 KayKit .gltf files in assets/models/kaykit/weapons/.
const WEAPON_ARCHETYPES: Array[Dictionary] = [
	{"name": "Longsword", "model_key": "sword_1handed", "category": "melee_1h", "stagger": 24.0, "range": 3.6},
	{"name": "Greatsword", "model_key": "sword_2handed_color", "category": "melee_2h", "stagger": 34.0, "range": 4.2},
	{"name": "Hatchet", "model_key": "axe_1handed", "category": "melee_1h", "stagger": 26.0, "range": 3.4},
	{"name": "Greataxe", "model_key": "axe_2handed", "category": "melee_2h", "stagger": 36.0, "range": 4.0},
	{"name": "Dagger", "model_key": "dagger", "category": "melee_1h", "stagger": 18.0, "range": 3.0},
	{"name": "Crossbow", "model_key": "crossbow_1handed", "category": "crossbow", "stagger": 18.0, "range": 13.0},
	{"name": "Arbalest", "model_key": "crossbow_2handed", "category": "crossbow", "stagger": 24.0, "range": 15.0},
	{"name": "Wand", "model_key": "wand", "category": "wand", "stagger": 16.0, "range": 12.5},
	{"name": "Staff", "model_key": "staff", "category": "staff", "stagger": 22.0, "range": 13.5},
]

const OFFHAND_ARCHETYPES: Array[Dictionary] = [
	{"name": "Badge Shield", "model_key": "shield_badge_color"},
	{"name": "Round Shield", "model_key": "shield_round_color"},
	{"name": "Spiked Shield", "model_key": "shield_spikes_color"},
	{"name": "Tower Shield", "model_key": "shield_square_color"},
	{"name": "Spellbook", "model_key": "spellbook_closed"},
	{"name": "Grimoire", "model_key": "spellbook_open"},
	{"name": "Quiver", "model_key": "quiver"},
]

var max_bag_slots: int = 40
var gold: int = 120
var inventory: Array[Dictionary] = []
var gems: Array[String] = ["ruby", "emerald"]
var equipped_armor: Dictionary = {} # EQUIP_SLOTS key -> item dict
var _next_uid: int = 1


static func normalize_rarity(raw: String) -> String:
	var r := raw.to_lower()
	match r:
		"magic", "common", "uncommon", "rare":
			return "magic"
		"unique", "epic", "relic", "mythic", "legendary":
			return "unique"
		"set":
			return "set"
		_:
			return "magic"


static func get_rarity_color(raw: String) -> Color:
	return RARITY_COLORS.get(normalize_rarity(raw), RARITY_COLORS["magic"])


func create_starter_items() -> void:
	if not equipped_armor.has("weapon_a"):
		var wa := make_item("Iron Longsword", "weapon", "magic", "physical", 4.0, 0.0, 1, 40.0, 45)
		wa["model_key"] = "sword_1handed"
		wa["weapon_category"] = "melee_1h"
		wa["stagger"] = 24.0
		wa["life_drain_pct"] = 0.0
		equipped_armor["weapon_a"] = wa
	if not equipped_armor.has("weapon_b"):
		var wb := make_item("Phantom Fang", "weapon", "unique", "ethereal", 6.0, 0.0, 1, 38.0, 75)
		wb["model_key"] = "dagger"
		wb["weapon_category"] = "melee_1h"
		wb["stagger"] = 20.0
		wb["life_drain_pct"] = 6.0
		equipped_armor["weapon_b"] = wb
	if not equipped_armor.has("offhand"):
		var oh := make_item("Oathkeeper Buckler", "offhand", "magic", "physical", 2.0, 18.0, 0, 0.0, 30)
		oh["model_key"] = "shield_badge_color"
		equipped_armor["offhand"] = oh
	if not equipped_armor.has("chest"):
		equipped_armor["chest"] = make_item("Ashen Coat", "chest", "magic", "physical", 0.0, 20.0, 0, 0.0, 25)
	if not equipped_armor.has("ring_1"):
		equipped_armor["ring_1"] = make_item("Tarnished Band", "ring", "magic", "physical", 4.0, 10.0, 1, 0.0, 35)


func make_item(
	item_name: String,
	slot: String,
	rarity: String,
	damage_type: String,
	might_bonus: float,
	hp_bonus: float,
	max_sockets: int,
	base_damage: float,
	gold_value: int,
	set_id: String = ""
) -> Dictionary:
	var uid := _next_uid
	_next_uid += 1
	var norm_r := normalize_rarity(rarity)
	if set_id != "":
		norm_r = "set"
	var sockets_arr: Array[String] = []
	for _i in range(max_sockets):
		sockets_arr.append("")
	return {
		"uid": uid,
		"name": item_name,
		"slot": slot, # "weapon", "offhand", "helm", "chest", "gloves", "boots", "amulet", "ring"
		"rarity": norm_r,
		"damage_type": damage_type,
		"base_damage": base_damage,
		"might_bonus": might_bonus,
		"hp_bonus": hp_bonus,
		"sockets": sockets_arr,
		"gold_value": gold_value,
		"upgrade_lvl": 0,
		"affix": "",
		"set_id": set_id,
		"locked": false,
		"model_key": "sword_1handed" if slot == "weapon" else ("shield_badge_color" if slot == "offhand" else ""),
		"weapon_category": "melee_1h" if slot == "weapon" else "",
		"stagger": 24.0 if slot == "weapon" else 0.0,
		"life_drain_pct": 0.0,
	}


func generate_loot(level: int, guaranteed_rarity: String = "", diff_unique_bonus: float = 0.0, diff_set_bonus: float = 0.0) -> Dictionary:
	var rarity := ""
	if guaranteed_rarity != "":
		rarity = normalize_rarity(guaranteed_rarity)
	else:
		var r := randf()
		var set_thr := clampf(0.10 + diff_set_bonus, 0.0, 0.30)
		var uniq_thr := clampf(set_thr + 0.18 + diff_unique_bonus, set_thr, 0.72)
		if r < set_thr:
			rarity = "set"
		elif r < uniq_thr:
			rarity = "unique"
		else:
			rarity = "magic"

	var mult: float = float(RARITY_MULT.get(rarity, 1.25))
	var slots := ["weapon", "offhand", "helm", "chest", "gloves", "boots", "amulet", "ring"]
	var slot: String = slots[randi() % slots.size()]
	var dmg_types := ["physical", "ethereal", "psychic"]
	var dmg_type: String = dmg_types[randi() % dmg_types.size()] if slot == "weapon" else "physical"

	var model_key := ""
	var weapon_cat := ""
	var stagger := 0.0
	var base_word := ""
	if slot == "weapon":
		var wa: Dictionary = WEAPON_ARCHETYPES[randi() % WEAPON_ARCHETYPES.size()]
		base_word = wa["name"]
		model_key = wa["model_key"]
		weapon_cat = wa["category"]
		stagger = float(wa["stagger"])
	elif slot == "offhand":
		var oa: Dictionary = OFFHAND_ARCHETYPES[randi() % OFFHAND_ARCHETYPES.size()]
		base_word = oa["name"]
		model_key = oa["model_key"]
	else:
		var base_names := {
			"helm": ["Helm", "Visor", "Crown"],
			"chest": ["Brigandine", "Cuirass", "Shroud"],
			"gloves": ["Gauntlets", "Grips", "Bracers"],
			"boots": ["Greaves", "Sabatons", "Treads"],
			"amulet": ["Pendant", "Talisman", "Locket"],
			"ring": ["Signet", "Band", "Loop"],
		}
		var pool: Array = base_names[slot]
		base_word = pool[randi() % pool.size()]

	var set_id := ""
	var prefix := "Runed"
	if rarity == "unique":
		prefix = ["Sanctified", "Hollow", "Odyssey", "Sunforged"][randi() % 4]
	elif rarity == "set":
		var set_keys: Array = SET_DEFS.keys()
		set_id = String(set_keys[randi() % set_keys.size()])
		prefix = String(SET_DEFS[set_id]["name"]).split(" ")[0]
	else:
		prefix = ["Runed", "Tempered", "Gilded"][randi() % 3]

	var item_name := "%s %s" % [prefix, base_word]
	if slot == "weapon" and dmg_type != "physical":
		item_name += " (%s)" % dmg_type.capitalize()

	var sockets := 0
	if rarity == "magic":
		sockets = 1 if randf() < 0.55 else 0
	elif rarity == "set":
		sockets = 1 if randf() < 0.5 else 2
	elif rarity == "unique":
		sockets = 2 if randf() < 0.65 else 3

	var dmg := (28.0 + float(level) * 5.0) * mult if slot == "weapon" else 0.0
	var might := (3.0 + float(level) * 1.5) * mult if slot in ["weapon", "ring", "amulet", "gloves"] else 1.5 * mult
	var hp := (18.0 + float(level) * 6.0) * mult if slot in ["helm", "chest", "boots", "offhand"] else 8.0 * mult
	var value := int(round((28.0 + float(level) * 12.0) * mult))
	var item := make_item(item_name, slot, rarity, dmg_type, round(might), round(hp), sockets, round(dmg), value, set_id)
	item["model_key"] = model_key
	item["weapon_category"] = weapon_cat
	item["stagger"] = stagger

	if rarity == "unique" or (rarity == "set" and randf() < 0.65) or (rarity == "magic" and randf() < 0.45):
		var keys: Array = AFFIX_DEFS.keys()
		item["affix"] = String(keys[randi() % keys.size()])
	return item


func make_heirloom_weapon(hero_name: String, arch: String, level: int) -> Dictionary:
	var dmg: float = roundf(42.0 + float(level) * 5.5)
	var item := make_item("%s's Oathblade" % hero_name, "weapon", "unique", "ethereal", roundf(8.0 + float(level) * 1.5), 25.0, 2, dmg, 180 + level * 20)
	item["model_key"] = "sword_2handed_color" if arch == "vanguard" else ("dagger" if arch == "nightstalker" else "staff")
	item["weapon_category"] = "melee_2h" if arch == "vanguard" else ("melee_1h" if arch == "nightstalker" else "staff")
	item["stagger"] = 30.0
	item["life_drain_pct"] = 5.0
	item["affix"] = "sunbell_grace"
	item["locked"] = true
	return item


func upgrade_item(item_uid: int) -> bool:
	var item := _find_item_by_uid(item_uid)
	if item.is_empty():
		return false
	var lvl: int = int(item.get("upgrade_lvl", 0))
	if lvl >= 5:
		return false
	var cost: int = 50 * (lvl + 1)
	if gold < cost:
		return false
	gold -= cost
	item["upgrade_lvl"] = lvl + 1
	item["might_bonus"] = round(float(item.get("might_bonus", 0.0)) + 3.0)
	item["hp_bonus"] = round(float(item.get("hp_bonus", 0.0)) + 12.0)
	if float(item.get("base_damage", 0.0)) > 0.0:
		item["base_damage"] = round(float(item["base_damage"]) + 6.0)
	item["gold_value"] = int(item.get("gold_value", 0)) + cost # Keeps 100% resale!
	return true


func toggle_lock(item_uid: int) -> bool:
	var item := _find_item_by_uid(item_uid)
	if item.is_empty():
		return false
	item["locked"] = not bool(item.get("locked", false))
	return bool(item["locked"])


func has_affix(affix_id: String) -> bool:
	for slot in equipped_armor.keys():
		if String(equipped_armor[slot].get("affix", "")) == affix_id:
			return true
	return false


func get_active_set_counts() -> Dictionary:
	var counts: Dictionary = {}
	for slot in equipped_armor.keys():
		var sid := String(equipped_armor[slot].get("set_id", ""))
		if sid != "" and SET_DEFS.has(sid):
			counts[sid] = int(counts.get(sid, 0)) + 1
	return counts


func resolve_target_slot(item_slot: String, preferred_slot: String = "") -> String:
	if preferred_slot != "" and EQUIP_SLOTS.has(preferred_slot):
		return preferred_slot
	if item_slot == "weapon":
		return "weapon_b" if (equipped_armor.has("weapon_a") and not equipped_armor.has("weapon_b")) else "weapon_a"
	if item_slot == "ring":
		return "ring_2" if (equipped_armor.has("ring_1") and not equipped_armor.has("ring_2")) else "ring_1"
	return item_slot


func get_stat_delta_vs_equipped(item: Dictionary, preferred_slot: String = "") -> Dictionary:
	var slot := resolve_target_slot(String(item.get("slot", "")), preferred_slot)
	var eq: Dictionary = equipped_armor.get(slot, {})
	return {
		"slot": slot,
		"damage": float(item.get("base_damage", 0.0)) - float(eq.get("base_damage", 0.0)),
		"might": float(item.get("might_bonus", 0.0)) - float(eq.get("might_bonus", 0.0)),
		"hp": float(item.get("hp_bonus", 0.0)) - float(eq.get("hp_bonus", 0.0)),
		"sockets": item.get("sockets", []).size() - eq.get("sockets", []).size(),
		"damage_type": String(item.get("damage_type", "physical")),
		"eq_name": String(eq.get("name", "Empty")),
	}


func add_to_bag(item: Dictionary) -> bool:
	if inventory.size() >= max_bag_slots:
		return false
	item["rarity"] = normalize_rarity(String(item.get("rarity", "magic")))
	inventory.append(item)
	return true


func sell_item_full_value(uid: int) -> int:
	for i in range(inventory.size()):
		if int(inventory[i]["uid"]) == uid:
			var item: Dictionary = inventory[i]
			if bool(item.get("locked", false)):
				return 0 # Locked items cannot be sold!
			for g in item.get("sockets", []):
				if String(g) != "":
					gems.append(String(g))
			var val: int = int(item.get("gold_value", 0))
			gold += val
			inventory.remove_at(i)
			return val
	return 0


func bulk_salvage_blue_unlocked() -> Dictionary:
	var sold_count := 0
	var total_gold := 0
	var kept: Array[Dictionary] = []
	for item in inventory:
		if normalize_rarity(String(item.get("rarity", "magic"))) == "magic" and not bool(item.get("locked", false)):
			for g in item.get("sockets", []):
				if String(g) != "":
					gems.append(String(g))
			total_gold += int(item.get("gold_value", 0))
			sold_count += 1
		else:
			kept.append(item)
	inventory = kept
	gold += total_gold
	return {"count": sold_count, "gold": total_gold}


func equip_item_from_bag(uid: int, preferred_slot: String = "") -> Dictionary:
	for i in range(inventory.size()):
		if int(inventory[i]["uid"]) == uid:
			var item: Dictionary = inventory[i]
			var target_slot := resolve_target_slot(String(item.get("slot", "")), preferred_slot)
			if not EQUIP_SLOTS.has(target_slot):
				return {}
			inventory.remove_at(i)
			if equipped_armor.has(target_slot):
				inventory.append(equipped_armor[target_slot])
			equipped_armor[target_slot] = item
			return item
	return {}


## Backward-compatible wrapper retained for existing callers/tests.
func equip_armor_from_bag(uid: int) -> Dictionary:
	return equip_item_from_bag(uid)


func get_weapon_slot(idx: int) -> Dictionary:
	var key := "weapon_a" if idx == 0 else "weapon_b"
	if equipped_armor.has(key):
		return equipped_armor[key]
	if equipped_armor.has("weapon_a"):
		return equipped_armor["weapon_a"]
	return {"name": "Iron Longsword", "damage_type": "physical", "base_damage": 40.0, "stagger": 24.0, "life_drain_pct": 0.0, "model_key": "sword_1handed", "weapon_category": "melee_1h"}


func socket_gem_in_item(item_uid: int, gem_type: String) -> bool:
	if not GEM_DEFS.has(gem_type) or not gems.has(gem_type):
		return false
	var item := _find_item_by_uid(item_uid)
	if item.is_empty():
		return false
	var sockets: Array = item["sockets"]
	for i in range(sockets.size()):
		if String(sockets[i]) == "":
			sockets[i] = gem_type
			gems.erase(gem_type)
			return true
	return false


func extract_gems_free(item_uid: int) -> int:
	var item := _find_item_by_uid(item_uid)
	if item.is_empty():
		return 0
	var count := 0
	var sockets: Array = item["sockets"]
	for i in range(sockets.size()):
		if String(sockets[i]) != "":
			gems.append(String(sockets[i]))
			sockets[i] = ""
			count += 1
	return count


func extract_all_gems_free() -> int:
	var total := 0
	for slot in equipped_armor.keys():
		total += extract_gems_free(int(equipped_armor[slot]["uid"]))
	for item in inventory:
		total += extract_gems_free(int(item["uid"]))
	return total


func apply_gear_to_stats(stats: RefCounted) -> void:
	stats.remove_source("equipped_gear")
	stats.remove_source("set_bonuses")
	for slot in equipped_armor.keys():
		var item: Dictionary = equipped_armor[slot]
		if float(item.get("might_bonus", 0.0)) > 0.0:
			stats.add_modifier("equipped_gear", "might", "flat", float(item["might_bonus"]))
		if float(item.get("hp_bonus", 0.0)) > 0.0:
			stats.add_modifier("equipped_gear", "max_hp", "flat", float(item["hp_bonus"]))
		for g in item.get("sockets", []):
			var gname := String(g)
			if gname != "" and GEM_DEFS.has(gname):
				var gd: Dictionary = GEM_DEFS[gname]
				stats.add_modifier("equipped_gear", gd["stat"], gd["op"], float(gd["value"]))

	var counts := get_active_set_counts()
	for sid in counts.keys():
		var c: int = int(counts[sid])
		var sdef: Dictionary = SET_DEFS[sid]
		if c >= 2:
			for mod in sdef["bonus_2pc"]["mods"]:
				stats.add_modifier("set_bonuses", mod[0], mod[1], float(mod[2]))
		if c >= 4:
			for mod in sdef["bonus_4pc"]["mods"]:
				stats.add_modifier("set_bonuses", mod[0], mod[1], float(mod[2]))


func _find_item_by_uid(uid: int) -> Dictionary:
	for item in inventory:
		if int(item["uid"]) == uid:
			return item
	for slot in equipped_armor.keys():
		if int(equipped_armor[slot]["uid"]) == uid:
			return equipped_armor[slot]
	return {}


func to_dict() -> Dictionary:
	return {
		"gold": gold,
		"inventory": inventory.duplicate(true),
		"gems": gems.duplicate(),
		"equipped_armor": equipped_armor.duplicate(true),
		"next_uid": _next_uid,
	}


func from_dict(data: Dictionary) -> void:
	gold = int(data.get("gold", gold))
	inventory.clear()
	for it in data.get("inventory", []):
		var copy: Dictionary = it.duplicate(true)
		_normalize_item_dict(copy)
		inventory.append(copy)
	gems.clear()
	for g in data.get("gems", []):
		gems.append(String(g))
	equipped_armor.clear()
	var raw_eq: Dictionary = data.get("equipped_armor", {})
	for k in raw_eq.keys():
		var target_k := String(k)
		if target_k == "ring":
			target_k = "ring_1"
		elif target_k == "weapon":
			target_k = "weapon_a"
		var copy: Dictionary = raw_eq[k].duplicate(true)
		_normalize_item_dict(copy)
		equipped_armor[target_k] = copy
	_next_uid = int(data.get("next_uid", _next_uid))
	create_starter_items()


func _normalize_item_dict(it: Dictionary) -> void:
	it["rarity"] = normalize_rarity(String(it.get("rarity", "magic")))
	if not it.has("locked"): it["locked"] = false
	if not it.has("set_id"): it["set_id"] = ""
	if not it.has("upgrade_lvl"): it["upgrade_lvl"] = 0
	if not it.has("affix"): it["affix"] = ""
	if not it.has("model_key"): it["model_key"] = "sword_1handed" if String(it.get("slot", "")) == "weapon" else ""
	if not it.has("weapon_category"): it["weapon_category"] = "melee_1h" if String(it.get("slot", "")) == "weapon" else ""
	if not it.has("stagger"): it["stagger"] = 24.0 if String(it.get("slot", "")) == "weapon" else 0.0
	if not it.has("life_drain_pct"): it["life_drain_pct"] = 0.0
