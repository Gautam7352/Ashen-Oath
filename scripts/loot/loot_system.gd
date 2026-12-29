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

## Build-defining affixes matching docs/level-design-and-interactivity.md & docs/fun-research-and-plan.md!
const AFFIX_DEFS: Dictionary = {
	"chain_spark": {"name": "Chain-Spark", "desc": "20% hit chance to zap nearby foe"},
	"frost_step": {"name": "Frost-Step", "desc": "Dodging chills nearby enemies"},
	"soul_reaper": {"name": "Soul-Reaper", "desc": "+20% dmg to spectral foes"},
	"executioner": {"name": "Executioner", "desc": "+35% dmg vs <30% HP foes"},
	"vampiric_edge": {"name": "Vampiric Edge", "desc": "+6% Life Drain"},
	"sunbell_grace": {"name": "Sunbell's Grace", "desc": "Takedowns restore +0.25 extra potion"},
	"ember_dodge": {"name": "Ember-Dodge", "desc": "Dodging leaves a burning trail"},
	"arcane_echo": {"name": "Arcane Echo", "desc": "Skills have 22% chance to echo at 50% power"},
	"stagger_surge": {"name": "Stagger Surge", "desc": "Crits deal +40% stagger damage"},
}

const BRUISER_CLASSES: Array[String] = ["vanguard", "duelist", "dawnbreaker"]
const ROGUE_CLASSES: Array[String] = ["nightstalker", "zephyrblade"]
const CASTER_CLASSES: Array[String] = ["voidweaver", "pyromancer", "gravekeeper"]

const CLASS_BASE_NAMES: Dictionary = {
	"bruiser": {
		"weapon": ["Blade", "Axe", "Halberd", "Greatsword"],
		"helm": ["Helm", "Visor", "Greathelm"],
		"chest": ["Brigandine", "Cuirass", "Plate"],
		"ring": ["Signet", "Band", "Bulwark Loop"],
	},
	"rogue": {
		"weapon": ["Dagger", "Twinblade", "Fang", "Kris"],
		"helm": ["Hood", "Mask", "Cowl"],
		"chest": ["Coat", "Brigandine", "Shadow Mail"],
		"ring": ["Band", "Coil", "Loop"],
	},
	"caster": {
		"weapon": ["Staff", "Orb", "Wand", "Tome"],
		"helm": ["Circlet", "Crown", "Diadem"],
		"chest": ["Robe", "Shroud", "Vestments"],
		"ring": ["Signet", "Focus Band", "Astral Loop"],
	},
}

const RARE_PITY_THRESHOLD: int = 8

var max_bag_slots: int = 40
var gold: int = 120
var inventory: Array[Dictionary] = []
var gems: Array[String] = ["ruby", "emerald"]
var equipped_armor: Dictionary = {} # slot -> item dict
var equipped_weapons: Array[Dictionary] = [{}, {}] # Slot A (0), Slot B (1)
var active_weapon_slot: int = 0
var drops_since_rare: int = 0
var _next_uid: int = 1


static func get_affix_description(affix_id: String) -> String:
	if AFFIX_DEFS.has(affix_id):
		return String(AFFIX_DEFS[affix_id].get("desc", ""))
	return ""


static func _get_class_family(origin_class: String) -> String:
	var c := origin_class.to_lower()
	if BRUISER_CLASSES.has(c):
		return "bruiser"
	if ROGUE_CLASSES.has(c):
		return "rogue"
	if CASTER_CLASSES.has(c):
		return "caster"
	return ""


func create_starter_items() -> void:
	if equipped_armor.is_empty():
		equipped_armor["chest"] = make_item("Ashen Coat", "chest", "common", "physical", 0, 15, 0, 0, 20)
		equipped_armor["ring"] = make_item("Tarnished Band", "ring", "uncommon", "physical", 4, 10, 1, 0, 35)
	if equipped_weapons.size() < 2:
		equipped_weapons = [{}, {}]
	if equipped_weapons[0].is_empty():
		equipped_weapons[0] = make_item("Iron Longsword", "weapon", "common", "physical", 0, 0, 0, 40.0, 25)
	if equipped_weapons[1].is_empty():
		equipped_weapons[1] = make_item("Phantom Fang", "weapon", "uncommon", "ethereal", 0, 0, 0, 38.0, 40)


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
	focus_bonus: float = 0.0,
	agility_bonus: float = 0.0,
	vitality_bonus: float = 0.0,
	crit_bonus: float = 0.0,
	affix: String = ""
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
		"focus_bonus": focus_bonus,
		"agility_bonus": agility_bonus,
		"vitality_bonus": vitality_bonus,
		"crit_bonus": crit_bonus,
		"sockets": sockets_arr,
		"gold_value": gold_value,
		"upgrade_lvl": 0,
		"affix": affix,
	}


func generate_loot(
	level: int,
	guaranteed_rarity: String = "",
	origin_class: String = "",
	is_boss: bool = false
) -> Dictionary:
	var rarity := guaranteed_rarity
	if rarity == "":
		var r := randf()
		var relic_chance: float = 0.03 if level >= 5 else (0.02 if level >= 3 else 0.01)
		if is_boss:
			if r < 0.14: rarity = "mythic"
			elif r < 0.32: rarity = "relic"
			else: rarity = "epic"
		elif drops_since_rare >= RARE_PITY_THRESHOLD:
			if r < 0.05: rarity = "mythic"
			elif r < 0.05 + relic_chance + 0.02: rarity = "relic"
			elif r < 0.32: rarity = "epic"
			else: rarity = "rare"
		else:
			if r < 0.03: rarity = "mythic"
			elif r < 0.03 + relic_chance: rarity = "relic"
			elif r < 0.15: rarity = "epic"
			elif r < 0.36: rarity = "rare"
			elif r < 0.68: rarity = "uncommon"
			else: rarity = "common"

	var r_idx: int = RARITY_ORDER.find(rarity)
	if r_idx >= RARITY_ORDER.find("rare"):
		drops_since_rare = 0
	else:
		drops_since_rare += 1

	var mult: float = float(RARITY_MULT.get(rarity, 1.0))
	var slots := ["weapon", "helm", "chest", "ring"]
	var slot: String = slots[randi() % slots.size()]

	# 70/30 class-weighted item family roll (30% cross-class for multi-class discovery!)
	var all_families: Array[String] = ["bruiser", "rogue", "caster"]
	var preferred := _get_class_family(origin_class)
	var family: String = ""
	if preferred != "":
		if randf() < 0.70:
			family = preferred
		else:
			var cross: Array[String] = []
			for f in all_families:
				if f != preferred:
					cross.append(f)
			family = cross[randi() % cross.size()]
	else:
		family = all_families[randi() % all_families.size()]

	var dmg_type := "physical"
	if slot == "weapon":
		if family == "caster":
			var c_types := ["ethereal", "psychic", "fire"]
			dmg_type = c_types[randi() % c_types.size()]
		elif family == "rogue":
			var r_types := ["ethereal", "physical"]
			dmg_type = r_types[randi() % r_types.size()]
		else:
			var b_types := ["physical", "physical", "ethereal"]
			dmg_type = b_types[randi() % b_types.size()]

	var prefixes := {
		"common": "Worn", "uncommon": "Tempered", "rare": "Runed",
		"epic": "Hollow", "relic": "Sanctified", "mythic": "Odyssey",
	}
	var family_names: Dictionary = CLASS_BASE_NAMES[family]
	var pool: Array = family_names[slot]
	var item_name := "%s %s" % [prefixes[rarity], pool[randi() % pool.size()]]
	if slot == "weapon" and dmg_type != "physical":
		item_name += " (%s)" % dmg_type.capitalize()

	var sockets := 0
	if rarity == "rare": sockets = 1
	elif rarity in ["epic", "relic"]: sockets = 2
	elif rarity == "mythic": sockets = 3

	var dmg := (28.0 + float(level) * 5.0) * mult if slot == "weapon" else 0.0
	var might := 0.0
	var focus := 0.0
	var agility := 0.0
	var vitality := 0.0
	var crit_bonus := 0.0
	var hp := (18.0 + float(level) * 6.0) * mult if slot in ["helm", "chest"] else 8.0 * mult

	if family == "bruiser":
		might = (3.5 + float(level) * 1.6) * mult if slot in ["weapon", "ring"] else 2.0 * mult
		vitality = (2.0 + float(level) * 0.8) * mult if slot in ["helm", "chest"] else 1.0 * mult
		hp *= 1.15
	elif family == "rogue":
		agility = (3.0 + float(level) * 1.2) * mult if slot in ["weapon", "ring"] else 1.8 * mult
		might = (2.0 + float(level) * 0.9) * mult if slot in ["weapon", "ring"] else 1.0 * mult
		crit_bonus = snappedf((0.025 if slot in ["weapon", "ring"] else 0.015) * mult, 0.005)
	else: # caster
		focus = (3.5 + float(level) * 1.5) * mult if slot in ["weapon", "ring"] else 2.0 * mult
		vitality = (1.5 + float(level) * 0.7) * mult if slot in ["helm", "chest"] else 1.0 * mult
		might = 1.0 * mult
		if slot in ["weapon", "ring"] and rarity in ["epic", "relic", "mythic"]:
			crit_bonus = snappedf(0.015 * mult, 0.005)

	var value := int(round((25.0 + float(level) * 12.0) * mult))
	var affix := ""
	if rarity in ["rare", "epic", "relic", "mythic"]:
		var keys: Array = AFFIX_DEFS.keys()
		affix = String(keys[randi() % keys.size()])

	var item := make_item(
		item_name,
		slot,
		rarity,
		dmg_type,
		round(might),
		round(hp),
		sockets,
		round(dmg),
		value,
		round(focus),
		round(agility),
		round(vitality),
		crit_bonus,
		affix
	)
	item["item_family"] = family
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
	if String(item.get("slot", "")) == "weapon":
		item["base_damage"] = round(float(item.get("base_damage", 0.0)) + 6.0)
	if float(item.get("focus_bonus", 0.0)) > 0.0:
		item["focus_bonus"] = round(float(item.get("focus_bonus", 0.0)) + 3.0)
	if float(item.get("agility_bonus", 0.0)) > 0.0:
		item["agility_bonus"] = round(float(item.get("agility_bonus", 0.0)) + 2.0)
	if float(item.get("vitality_bonus", 0.0)) > 0.0:
		item["vitality_bonus"] = round(float(item.get("vitality_bonus", 0.0)) + 2.0)
	item["gold_value"] = int(item.get("gold_value", 0)) + cost # Keeps 100% resale!
	return true


func has_affix(affix_id: String) -> bool:
	if affix_id == "":
		return false
	for slot in equipped_armor.keys():
		if String(equipped_armor[slot].get("affix", "")) == affix_id:
			return true
	for w in equipped_weapons:
		if not w.is_empty() and String(w.get("affix", "")) == affix_id:
			return true
	return false


func get_stat_delta_vs_equipped(item: Dictionary, weapon_slot: int = -1) -> Dictionary:
	var slot: String = String(item.get("slot", ""))
	var eq: Dictionary = {}
	if slot == "weapon":
		var wslot: int = clampi(weapon_slot if weapon_slot >= 0 else active_weapon_slot, 0, maxi(0, equipped_weapons.size() - 1))
		if wslot < equipped_weapons.size():
			eq = equipped_weapons[wslot]
	else:
		eq = equipped_armor.get(slot, {})
	return {
		"might": float(item.get("might_bonus", 0.0)) - float(eq.get("might_bonus", 0.0)),
		"hp": float(item.get("hp_bonus", 0.0)) - float(eq.get("hp_bonus", 0.0)),
		"base_damage": float(item.get("base_damage", 0.0)) - float(eq.get("base_damage", 0.0)),
		"damage_type": String(item.get("damage_type", "physical")),
		"crit_bonus": float(item.get("crit_bonus", 0.0)) - float(eq.get("crit_bonus", 0.0)),
		"focus_bonus": float(item.get("focus_bonus", 0.0)) - float(eq.get("focus_bonus", 0.0)),
		"agility_bonus": float(item.get("agility_bonus", 0.0)) - float(eq.get("agility_bonus", 0.0)),
		"vitality_bonus": float(item.get("vitality_bonus", 0.0)) - float(eq.get("vitality_bonus", 0.0)),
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


func sell_junk(max_rarity: String = "uncommon") -> Dictionary:
	var max_idx: int = RARITY_ORDER.find(max_rarity)
	if max_idx < 0:
		max_idx = 1
	var sold_count: int = 0
	var gold_earned: int = 0
	for i in range(inventory.size() - 1, -1, -1):
		var item: Dictionary = inventory[i]
		var r_idx: int = RARITY_ORDER.find(String(item.get("rarity", "common")))
		if r_idx >= 0 and r_idx <= max_idx:
			for g in item.get("sockets", []):
				if String(g) != "":
					gems.append(String(g))
			var val: int = int(item.get("gold_value", 0))
			gold += val
			gold_earned += val
			sold_count += 1
			inventory.remove_at(i)
	return {"count": sold_count, "gold": gold_earned}


func equip_weapon_from_bag(idx: int, weapon_slot: int = 0) -> Dictionary:
	if idx < 0 or idx >= inventory.size():
		return {}
	var item: Dictionary = inventory[idx]
	if String(item.get("slot", "")) != "weapon":
		return {}
	var wslot: int = clampi(weapon_slot, 0, 1)
	inventory.remove_at(idx)
	while equipped_weapons.size() < 2:
		equipped_weapons.append({})
	var prev: Dictionary = equipped_weapons[wslot]
	if not prev.is_empty():
		inventory.append(prev)
	equipped_weapons[wslot] = item
	active_weapon_slot = wslot
	return prev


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
		_apply_single_item_to_stats(equipped_armor[slot], stats)
	for w in equipped_weapons:
		if not w.is_empty():
			_apply_single_item_to_stats(w, stats)


func _apply_single_item_to_stats(item: Dictionary, stats: RefCounted) -> void:
	var might_b: float = float(item.get("might_bonus", 0.0))
	var hp_b: float = float(item.get("hp_bonus", 0.0))
	var focus_b: float = float(item.get("focus_bonus", 0.0))
	var agility_b: float = float(item.get("agility_bonus", 0.0))
	var vitality_b: float = float(item.get("vitality_bonus", 0.0))
	var crit_b: float = float(item.get("crit_bonus", 0.0))

	if might_b > 0.0:
		stats.add_modifier("equipped_gear", "might", "flat", might_b)
	if hp_b > 0.0:
		stats.add_modifier("equipped_gear", "max_hp", "flat", hp_b)
	if focus_b > 0.0:
		stats.add_modifier("equipped_gear", "focus", "flat", focus_b)
		stats.add_modifier("equipped_gear", "max_mana", "flat", focus_b * 4.0)
	if agility_b > 0.0:
		stats.add_modifier("equipped_gear", "agility", "flat", agility_b)
		stats.add_modifier("equipped_gear", "crit_chance", "flat", agility_b * 0.005)
	if vitality_b > 0.0:
		stats.add_modifier("equipped_gear", "vitality", "flat", vitality_b)
		stats.add_modifier("equipped_gear", "max_hp", "flat", vitality_b * 6.0)
	if crit_b > 0.0:
		stats.add_modifier("equipped_gear", "crit_chance", "flat", crit_b)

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
	for w in equipped_weapons:
		if not w.is_empty() and int(w.get("uid", -1)) == uid:
			return w
	return {}


func to_dict() -> Dictionary:
	return {
		"gold": gold,
		"inventory": inventory.duplicate(true),
		"gems": gems.duplicate(),
		"equipped_armor": equipped_armor.duplicate(true),
		"equipped_weapons": equipped_weapons.duplicate(true),
		"active_weapon_slot": active_weapon_slot,
		"drops_since_rare": drops_since_rare,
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
	equipped_weapons = [{}, {}]
	if data.has("equipped_weapons"):
		var saved_w: Array = data["equipped_weapons"]
		for i in range(mini(2, saved_w.size())):
			if saved_w[i] is Dictionary:
				equipped_weapons[i] = saved_w[i].duplicate(true)
	active_weapon_slot = clampi(int(data.get("active_weapon_slot", 0)), 0, 1)
	drops_since_rare = int(data.get("drops_since_rare", 0))
	_next_uid = int(data.get("next_uid", _next_uid))
