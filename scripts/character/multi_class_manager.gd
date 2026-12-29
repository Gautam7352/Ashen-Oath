class_name MultiClassManager
extends RefCounted

## Modular multi-class skill tree manager matching docs/game-design-spec.md.
## Players can unlock multiple archetypes, blend 4 active skills from ANY unlocked tree,
## and respec cleanly for free/modest gold.

const TREES: Dictionary = {
	"vanguard": {
		"name": "Vanguard",
		"role": "Armored Bruiser",
		"skills": [
			{
				"id": "shield_bash",
				"name": "Shield Bash",
				"type": "active",
				"damage_type": "physical",
				"cooldown": 5.0,
				"mana_cost": 15,
				"power_ratio": 1.65,
				"stagger": 50.0,
				"range": 3.8,
				"is_aoe": false,
				"heal_self": 0,
				"dash_distance": 1.5,
				"color": Color(0.95, 0.78, 0.35),
				"desc": "Heavy bash that deals massive stagger."
			},
			{
				"id": "cleave_arc",
				"name": "Cleave Arc",
				"type": "active",
				"damage_type": "physical",
				"cooldown": 4.0,
				"mana_cost": 12,
				"power_ratio": 1.35,
				"stagger": 25.0,
				"range": 4.5,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(0.92, 0.55, 0.28),
				"desc": "Wide sweeping melee AoE around you."
			},
			{
				"id": "unbreakable",
				"name": "Unbreakable",
				"type": "passive",
				"stat": "max_hp",
				"op": "flat",
				"value_per_rank": 35.0,
				"max_rank": 3,
				"desc": "+35 Max HP per rank."
			},
		],
	},
	"nightstalker": {
		"name": "Nightstalker",
		"role": "Agile Crit Hunter",
		"skills": [
			{
				"id": "shadowstep",
				"name": "Shadowstep",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 4.5,
				"mana_cost": 14,
				"power_ratio": 1.55,
				"stagger": 20.0,
				"range": 6.0,
				"is_aoe": false,
				"heal_self": 0,
				"dash_distance": 5.0,
				"color": Color(0.55, 0.85, 0.98),
				"desc": "Blink forward and strike with Ethereal edge."
			},
			{
				"id": "weakpoint",
				"name": "Weakpoint",
				"type": "passive",
				"stat": "crit_chance",
				"op": "flat",
				"value_per_rank": 0.08,
				"max_rank": 3,
				"desc": "+8% Crit Chance per rank."
			},
		],
	},
	"voidweaver": {
		"name": "Voidweaver",
		"role": "Dark Control Caster",
		"skills": [
			{
				"id": "rift_pulse",
				"name": "Rift Pulse",
				"type": "active",
				"damage_type": "psychic",
				"cooldown": 5.5,
				"mana_cost": 22,
				"power_ratio": 1.90,
				"stagger": 35.0,
				"range": 6.5,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(0.78, 0.35, 0.98),
				"desc": "Psychic AoE blast that bypasses enemy armor."
			},
			{
				"id": "soul_siphon",
				"name": "Soul Siphon",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 7.0,
				"mana_cost": 20,
				"power_ratio": 1.25,
				"stagger": 15.0,
				"range": 5.5,
				"is_aoe": true,
				"heal_self": 35,
				"dash_distance": 0.0,
				"color": Color(0.45, 0.95, 0.65),
				"desc": "Drain nearby foes with Ethereal energy, healing 35 HP."
			},
			{
				"id": "psychic_echo",
				"name": "Psychic Echo",
				"type": "passive",
				"stat": "might",
				"op": "add_pct",
				"value_per_rank": 0.12,
				"max_rank": 3,
				"desc": "+12% Damage Power per rank."
			},
		],
	},
}

var unlocked_trees: Array[String] = ["vanguard"]
var skill_points: int = 2
var oath_shards: int = 1 # Enough to unlock a second tree right away or via secrets
var invested_ranks: Dictionary = {"shield_bash": 1, "cleave_arc": 1}
var active_bar: Array[String] = ["shield_bash", "cleave_arc", "", ""]


func get_skill_def(skill_id: String) -> Dictionary:
	for tree_id in TREES.keys():
		for skill in TREES[tree_id]["skills"]:
			if skill["id"] == skill_id:
				var copy: Dictionary = skill.duplicate()
				copy["tree_id"] = tree_id
				return copy
	return {}


func is_tree_unlocked(tree_id: String) -> bool:
	return unlocked_trees.has(tree_id)


func unlock_tree(tree_id: String) -> bool:
	if not TREES.has(tree_id) or is_tree_unlocked(tree_id):
		return false
	if oath_shards < 1:
		return false
	oath_shards -= 1
	unlocked_trees.append(tree_id)
	return true


func invest_skill(skill_id: String) -> bool:
	var def := get_skill_def(skill_id)
	if def.is_empty():
		return false
	if not is_tree_unlocked(def["tree_id"]):
		return false
	if skill_points < 1:
		return false
	var current_rank: int = int(invested_ranks.get(skill_id, 0))
	var max_rank: int = int(def.get("max_rank", 5))
	if current_rank >= max_rank:
		return false
	invested_ranks[skill_id] = current_rank + 1
	skill_points -= 1
	if def["type"] == "active" and not active_bar.has(skill_id):
		for i in range(active_bar.size()):
			if active_bar[i] == "":
				active_bar[i] = skill_id
				break
	return true


func equip_active(slot_idx: int, skill_id: String) -> bool:
	if slot_idx < 0 or slot_idx >= active_bar.size():
		return false
	var def := get_skill_def(skill_id)
	if def.is_empty() or def["type"] != "active":
		return false
	if int(invested_ranks.get(skill_id, 0)) <= 0:
		return false
	# Remove duplicate from other slot
	for i in range(active_bar.size()):
		if active_bar[i] == skill_id:
			active_bar[i] = ""
	active_bar[slot_idx] = skill_id
	return true


func apply_passives_to_stats(stats: RefCounted) -> void:
	stats.remove_source("multiclass_passives")
	for skill_id in invested_ranks.keys():
		var rank: int = int(invested_ranks[skill_id])
		if rank <= 0:
			continue
		var def := get_skill_def(skill_id)
		if def.is_empty() or def["type"] != "passive":
			continue
		stats.add_modifier(
			"multiclass_passives",
			def["stat"],
			def["op"],
			float(def["value_per_rank"]) * float(rank)
		)


func respec() -> int:
	var refunded: int = 0
	for k in invested_ranks.keys():
		refunded += int(invested_ranks[k])
	invested_ranks.clear()
	skill_points += refunded
	active_bar = ["", "", "", ""]
	return refunded


func to_dict() -> Dictionary:
	return {
		"unlocked_trees": unlocked_trees.duplicate(),
		"skill_points": skill_points,
		"oath_shards": oath_shards,
		"invested_ranks": invested_ranks.duplicate(),
		"active_bar": active_bar.duplicate(),
	}


func from_dict(data: Dictionary) -> void:
	if data.has("unlocked_trees"):
		unlocked_trees.clear()
		for t in data["unlocked_trees"]:
			unlocked_trees.append(String(t))
	skill_points = int(data.get("skill_points", skill_points))
	oath_shards = int(data.get("oath_shards", oath_shards))
	invested_ranks = data.get("invested_ranks", {}).duplicate()
	if data.has("active_bar"):
		active_bar.clear()
		for s in data["active_bar"]:
			active_bar.append(String(s))
		while active_bar.size() < 4:
			active_bar.append("")
