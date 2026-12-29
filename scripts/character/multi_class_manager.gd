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
				"stat": "damage_pct",
				"op": "flat",
				"value_per_rank": 0.12,
				"max_rank": 3,
				"desc": "+12% Damage Power per rank."
			},
		],
	},
	"gravekeeper": {
		"name": "Gravekeeper",
		"role": "Undead Summoner",
		"skills": [
			{
				"id": "raise_thrall",
				"name": "Raise Thrall",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 10.0,
				"mana_cost": 26,
				"power_ratio": 1.15,
				"stagger": 15.0,
				"range": 4.8,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"summon_thrall": true,
				"color": Color(0.42, 0.94, 0.62),
				"desc": "Summon a Skeletal Thrall ally for 14s and blast nearby foes."
			},
			{
				"id": "bone_snare",
				"name": "Bone Snare",
				"type": "active",
				"damage_type": "psychic",
				"cooldown": 6.0,
				"mana_cost": 18,
				"power_ratio": 1.45,
				"stagger": 55.0,
				"range": 6.0,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(0.76, 0.85, 0.62),
				"desc": "Erupt psychic bone spikes staggering all nearby enemies."
			},
			{
				"id": "harvest",
				"name": "Harvest",
				"type": "passive",
				"stat": "life_drain_pct",
				"op": "flat",
				"value_per_rank": 3.0,
				"max_rank": 3,
				"desc": "+3% Life Drain per rank."
			},
		],
	},
	"dawnbreaker": {
		"name": "Dawnbreaker",
		"role": "Radiant Valkyrie",
		"skills": [
			{
				"id": "skyward_dive",
				"name": "Skyward Dive",
				"type": "active",
				"damage_type": "physical",
				"cooldown": 5.5,
				"mana_cost": 18,
				"power_ratio": 1.85,
				"stagger": 48.0,
				"range": 5.5,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 4.2,
				"color": Color(1.0, 0.84, 0.30),
				"desc": "Vault forward and slam down in a golden shockwave."
			},
			{
				"id": "radiant_sweep",
				"name": "Radiant Sweep",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 4.8,
				"mana_cost": 16,
				"power_ratio": 1.60,
				"stagger": 28.0,
				"range": 5.2,
				"is_aoe": true,
				"heal_self": 15,
				"dash_distance": 0.0,
				"color": Color(1.0, 0.92, 0.55),
				"desc": "Wide radiant arc effective against Wraiths; heals 15 HP."
			},
			{
				"id": "vanguard_grace",
				"name": "Vanguard Grace",
				"type": "passive",
				"stat": "crit_chance",
				"op": "flat",
				"value_per_rank": 0.06,
				"max_rank": 3,
				"desc": "+6% Crit Chance per rank."
			},
		],
	},
	"duelist": {
		"name": "Duelist",
		"role": "Finesse Swashbuckler",
		"skills": [
			{
				"id": "riposte_lunge",
				"name": "Riposte Lunge",
				"type": "active",
				"damage_type": "physical",
				"cooldown": 3.8,
				"mana_cost": 12,
				"power_ratio": 1.65,
				"stagger": 32.0,
				"range": 5.5,
				"is_aoe": false,
				"heal_self": 0,
				"dash_distance": 3.8,
				"color": Color(0.95, 0.72, 0.42),
				"desc": "Agile lunge piercing forward with high stagger."
			},
			{
				"id": "dagger_fan",
				"name": "Dagger Fan",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 4.4,
				"mana_cost": 14,
				"power_ratio": 1.40,
				"stagger": 18.0,
				"range": 6.0,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(0.45, 0.90, 0.98),
				"desc": "Throw spectral daggers hitting all nearby foes."
			},
			{
				"id": "momentum",
				"name": "Momentum",
				"type": "passive",
				"stat": "damage_pct",
				"op": "flat",
				"value_per_rank": 0.08,
				"max_rank": 3,
				"desc": "+8% Damage Power per rank."
			},
		],
	},
	"zephyrblade": {
		"name": "Zephyrblade",
		"role": "Speed Assassin",
		"skills": [
			{
				"id": "phantom_flurry",
				"name": "Phantom Flurry",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 4.2,
				"mana_cost": 15,
				"power_ratio": 1.75,
				"stagger": 26.0,
				"range": 4.8,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(0.58, 0.96, 0.95),
				"desc": "Blistering Ethereal blade storm around you."
			},
			{
				"id": "gale_dash",
				"name": "Gale Dash",
				"type": "active",
				"damage_type": "psychic",
				"cooldown": 4.6,
				"mana_cost": 16,
				"power_ratio": 1.65,
				"stagger": 30.0,
				"range": 6.5,
				"is_aoe": false,
				"heal_self": 0,
				"dash_distance": 5.2,
				"color": Color(0.90, 0.50, 1.0),
				"desc": "Blink through shadows delivering an armor-piercing cut."
			},
			{
				"id": "relentless",
				"name": "Relentless",
				"type": "passive",
				"stat": "crit_chance",
				"op": "flat",
				"value_per_rank": 0.08,
				"max_rank": 3,
				"desc": "+8% Crit Chance per rank."
			},
		],
	},
	"pyromancer": {
		"name": "Pyromancer",
		"role": "Elemental Sorcerer",
		"skills": [
			{
				"id": "cinder_nova",
				"name": "Cinder Nova",
				"type": "active",
				"damage_type": "ethereal",
				"cooldown": 5.0,
				"mana_cost": 20,
				"power_ratio": 1.85,
				"stagger": 34.0,
				"range": 6.2,
				"is_aoe": true,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(1.0, 0.48, 0.14),
				"desc": "Explosive ring of fire scorching all nearby enemies."
			},
			{
				"id": "frost_lance",
				"name": "Frost Lance",
				"type": "active",
				"damage_type": "psychic",
				"cooldown": 4.2,
				"mana_cost": 16,
				"power_ratio": 1.70,
				"stagger": 42.0,
				"range": 7.0,
				"is_aoe": false,
				"heal_self": 0,
				"dash_distance": 0.0,
				"color": Color(0.40, 0.88, 1.0),
				"desc": "Piercing glacial bolt bypassing armor."
			},
			{
				"id": "elemental_resonance",
				"name": "Elemental Resonance",
				"type": "passive",
				"stat": "damage_pct",
				"op": "flat",
				"value_per_rank": 0.12,
				"max_rank": 3,
				"desc": "+12% Elemental & Spell Power per rank."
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


func reset_for_class(arch: String) -> void:
	unlocked_trees.clear()
	if TREES.has(arch):
		unlocked_trees.append(arch)
	else:
		unlocked_trees.append("vanguard")
	invested_ranks.clear()
	var empty_bar: Array[String] = ["", "", "", ""]
	active_bar = empty_bar
	skill_points = 2
	oath_shards = 1
	var first_skills: Array = TREES[unlocked_trees[0]]["skills"]
	for s in first_skills:
		if s["type"] == "active" and skill_points > 0:
			invest_skill(s["id"])


func respec() -> int:
	var refunded: int = 0
	for k in invested_ranks.keys():
		refunded += int(invested_ranks[k])
	invested_ranks.clear()
	skill_points += refunded
	var empty_bar: Array[String] = ["", "", "", ""]
	active_bar = empty_bar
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
