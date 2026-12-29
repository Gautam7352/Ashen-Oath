class_name LootSystem
extends RefCounted

## Inventory, Equipment, Procedural Loot, Gem Sockets (free extraction!),
## and 100% Full-Value Resale Vendor matching docs/game-design-spec.md.

const RARITY_ORDER: Array[String] = ["common", "uncommon", "rare", "epic", "relic", "mythic"]
const RARITY_COLORS: Dictionary = {
	"common": Color(0.72, 0.72, 0.72),
	"uncommon": Color(0.30, 0.85, 0.39),
	"rare": Color(0.30, 0.65, 1.00),
	"epic": Color(0.70, 0.40, 1.00),
	"relic": Color(1.00, 0.62, 0.11),
	"mythic": Color(1.00, 0.23, 0.36),
}
const RARITY_MULT: Dictionary = {
	"common": 1.0, "uncommon": 1.2, "rare": 1.45,
	"epic": 1.75, "relic": 2.1, "mythic": 2.5,
}

const GEM_DEFS: Dictionary = {
	"ruby": {"name": "Ruby", "stat": "might", "op": "flat", "value": 12.0, "color": Color(0.95, 0.25, 0.25), "desc": "+12 Might"},
	"sapphire": {"name": "Sapphire", "stat": "max_mana", "op": "flat", "value": 25.0, "color": Color(0.28, 0.58, 1.0), "desc": "+25 Max Mana"},
	"emerald": {"name": "Emerald", "stat": "life_drain_pct", "op": "flat", "value": 4.0, "color": Color(0.25, 0.90, 0.48), "desc": "+4% Life Drain"},
	"amethyst": {"name": "Amethyst", "stat": "crit_chance", "op": "flat", "value": 0.06, "color": Color(0.78, 0.35, 1.0), "desc": "+6% Crit"},
	"diamond": {"name": "Diamond", "stat": "max_hp", "op": "flat", "value": 40.0, "color": Color(0.88, 0.96, 1.0), "desc": "+40 Max HP"},
}

## Build-defining affixes matching docs/level-design-and-interactivity.md!
const AFFIX_DEFS: Dictionary = {
	"chain_spark": {"name": "Chain-Spark", "desc": "20% hit chance to zap nearby foe"},
	"frost_step": {"name": "Frost-Step", "desc": "Dodging chills nearby enemies"},
	"soul_reaper": {"name": "Soul-Reaper", "desc": "+20% dmg to spectral foes"},
	"executioner": {"name": "Executioner", "desc": "+35% dmg vs <30% HP foes"},
	"vampiric_edge": {"name": "Vampiric Edge", "desc": "+6% Life Drain"},
	"sunbell_grace": {"name": "Sunbell's Grace", "desc": "Takedowns restore +0.25 extra potion"},
}

var max_bag_slots: int = 40
var gold: int = 120
var inventory: Array[Dictionary] = []
var gems: Array[String] = ["ruby", "emerald"]
var equipped_armor: Dictionary = {} # slot -> item dict
var _next_uid: int = 1


func create_starter_items() -> void:
	if equipped_armor.is_empty():
		equipped_armor["chest"] = make_item("Ashen Coat", "chest", "common", "physical", 0, 15, 0, 0, 20)
		equipped_armor["ring"] = make_item("Tarnished Band", "ring", "uncommon", "physical", 4, 10, 1, 0, 35)


func make_item(
	item_name: String,
	slot: String,
	rarity: String,
	damage_type: String,
	might_bonus: float,
	hp_bonus: float,
	max_sockets: int,
	base_damage: float,
	gold_value: int
) -> Dictionary:
	var uid := _next_uid
	_next_uid += 1
	var sockets_arr: Array[String] = []
	for _i in range(max_sockets):
		sockets_arr.append("")
	return {
		"uid": uid,
		"name": item_name,
		"slot": slot, # "weapon", "helm", "chest", "ring"
		"rarity": rarity,
		"damage_type": damage_type,
		"base_damage": base_damage,
		"might_bonus": might_bonus,
		"hp_bonus": hp_bonus,
		"sockets": sockets_arr,
		"gold_value": gold_value,
	}


func generate_loot(level: int, guaranteed_rarity: String = "") -> Dictionary:
	var rarity := guaranteed_rarity
	if rarity == "":
		var r := randf()
		if r < 0.04: rarity = "mythic"
		elif r < 0.14: rarity = "epic"
		elif r < 0.36: rarity = "rare"
		elif r < 0.68: rarity = "uncommon"
		else: rarity = "common"

	var mult: float = float(RARITY_MULT.get(rarity, 1.0))
	var slots := ["weapon", "helm", "chest", "ring"]
	var slot: String = slots[randi() % slots.size()]
	var dmg_types := ["physical", "ethereal", "psychic"]
	var dmg_type: String = dmg_types[randi() % dmg_types.size()] if slot == "weapon" else "physical"

	var prefixes := {
		"common": "Worn", "uncommon": "Tempered", "rare": "Runed",
		"epic": "Hollow", "relic": "Sanctified", "mythic": "Odyssey",
	}
	var base_names := {
		"weapon": ["Blade", "Cleaver", "Fang", "Halberd"],
		"helm": ["Helm", "Visor", "Crown"],
		"chest": ["Brigandine", "Cuirass", "Shroud"],
		"ring": ["Signet", "Band", "Loop"],
	}
	var pool: Array = base_names[slot]
	var item_name := "%s %s" % [prefixes[rarity], pool[randi() % pool.size()]]
	if slot == "weapon" and dmg_type != "physical":
		item_name += " (%s)" % dmg_type.capitalize()

	var sockets := 0
	if rarity == "rare": sockets = 1
	elif rarity in ["epic", "relic"]: sockets = 2
	elif rarity == "mythic": sockets = 3

	var dmg := (28.0 + float(level) * 5.0) * mult if slot == "weapon" else 0.0
	var might := (3.0 + float(level) * 1.5) * mult if slot in ["weapon", "ring"] else 1.5 * mult
	var hp := (18.0 + float(level) * 6.0) * mult if slot in ["helm", "chest"] else 8.0 * mult
	var value := int(round((25.0 + float(level) * 12.0) * mult))
	var item := make_item(item_name, slot, rarity, dmg_type, round(might), round(hp), sockets, round(dmg), value)
	item["upgrade_lvl"] = 0
	if rarity in ["rare", "epic", "relic", "mythic"]:
		var keys: Array = AFFIX_DEFS.keys()
		item["affix"] = keys[randi() % keys.size()]
	else:
		item["affix"] = ""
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
	item["gold_value"] = int(item.get("gold_value", 0)) + cost # Keeps 100% resale!
	return true


func has_affix(affix_id: String) -> bool:
	for slot in equipped_armor.keys():
		if String(equipped_armor[slot].get("affix", "")) == affix_id:
			return true
	return false


func get_stat_delta_vs_equipped(item: Dictionary) -> Dictionary:
	var slot: String = String(item.get("slot", ""))
	var eq: Dictionary = equipped_armor.get(slot, {})
	return {
		"might": float(item.get("might_bonus", 0.0)) - float(eq.get("might_bonus", 0.0)),
		"hp": float(item.get("hp_bonus", 0.0)) - float(eq.get("hp_bonus", 0.0)),
	}


func add_to_bag(item: Dictionary) -> bool:
	if inventory.size() >= max_bag_slots:
		return false
	inventory.append(item)
	return true


func sell_item_full_value(uid: int) -> int:
	for i in range(inventory.size()):
		if int(inventory[i]["uid"]) == uid:
			var item: Dictionary = inventory[i]
			# Automatically return any socketed gems for free before selling!
			for g in item.get("sockets", []):
				if String(g) != "":
					gems.append(String(g))
			var val: int = int(item.get("gold_value", 0))
			gold += val
			inventory.remove_at(i)
			return val
	return 0


func equip_armor_from_bag(uid: int) -> Dictionary:
	for i in range(inventory.size()):
		if int(inventory[i]["uid"]) == uid:
			var item: Dictionary = inventory[i]
			var slot: String = item["slot"]
			if slot == "weapon":
				return {}
			inventory.remove_at(i)
			if equipped_armor.has(slot):
				inventory.append(equipped_armor[slot])
			equipped_armor[slot] = item
			return item
	return {}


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


func apply_gear_to_stats(stats: RefCounted) -> void:
	stats.remove_source("equipped_gear")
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
		inventory.append(it.duplicate(true))
	gems.clear()
	for g in data.get("gems", []):
		gems.append(String(g))
	equipped_armor = data.get("equipped_armor", {}).duplicate(true)
	_next_uid = int(data.get("next_uid", _next_uid))
