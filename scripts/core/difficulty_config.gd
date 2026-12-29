class_name DifficultyConfig
extends RefCounted

## Centralized Easy / Medium / Hard + independent Oathbound challenge config.
## Applied to enemy HP/DMG/windups, boss death regen, potion refill, XP/Gold, and loot rarity.

const MODES: Array[String] = ["easy", "medium", "hard"]

const DEFS: Dictionary = {
	"easy": {
		"id": "easy",
		"label": "Easy",
		"subtitle": "Story",
		"desc": "0.70x enemy HP, 0.65x DMG, 1.20x slower windups, 0% death regen, 1.15x potion refill.",
		"enemy_hp_mult": 0.70,
		"enemy_dmg_mult": 0.65,
		"windup_mult": 1.20,
		"boss_death_regen": 0.0,
		"potion_refill_mult": 1.15,
		"xp_mult": 1.0,
		"gold_mult": 1.0,
		"unique_bonus_weight": 0.0,
		"set_bonus_weight": 0.0,
	},
	"medium": {
		"id": "medium",
		"label": "Medium",
		"subtitle": "Standard",
		"desc": "1.00x enemy HP/DMG, standard windups, 0% death regen, standard rewards.",
		"enemy_hp_mult": 1.0,
		"enemy_dmg_mult": 1.0,
		"windup_mult": 1.0,
		"boss_death_regen": 0.0,
		"potion_refill_mult": 1.0,
		"xp_mult": 1.0,
		"gold_mult": 1.0,
		"unique_bonus_weight": 0.0,
		"set_bonus_weight": 0.0,
	},
	"hard": {
		"id": "hard",
		"label": "Hard",
		"subtitle": "Oathsworn",
		"desc": "1.45x enemy HP, 1.35x DMG, 0.88x snappier windups, bosses regen 10% on death, +25% Gold/XP & higher Unique/Set drops.",
		"enemy_hp_mult": 1.45,
		"enemy_dmg_mult": 1.35,
		"windup_mult": 0.88,
		"boss_death_regen": 0.10,
		"potion_refill_mult": 0.95,
		"xp_mult": 1.25,
		"gold_mult": 1.25,
		"unique_bonus_weight": 0.12,
		"set_bonus_weight": 0.05,
	},
}

const OATHBOUND_BONUS: Dictionary = {
	"xp_mult": 0.15,
	"gold_mult": 0.15,
	"unique_bonus_weight": 0.08,
	"set_bonus_weight": 0.04,
}


static func normalize_mode(mode: String) -> String:
	var m := mode.to_lower()
	return m if DEFS.has(m) else "medium"


static func get_def(mode: String, oathbound: bool = false) -> Dictionary:
	var m := normalize_mode(mode)
	var base: Dictionary = DEFS[m].duplicate()
	base["oathbound"] = oathbound
	if oathbound:
		base["xp_mult"] = float(base["xp_mult"]) + float(OATHBOUND_BONUS["xp_mult"])
		base["gold_mult"] = float(base["gold_mult"]) + float(OATHBOUND_BONUS["gold_mult"])
		base["unique_bonus_weight"] = float(base["unique_bonus_weight"]) + float(OATHBOUND_BONUS["unique_bonus_weight"])
		base["set_bonus_weight"] = float(base["set_bonus_weight"]) + float(OATHBOUND_BONUS["set_bonus_weight"])
	return base


static func get_boss_hp_after_death(max_hp: int, current_hp: int, mode: String, oathbound: bool = false) -> int:
	if current_hp <= 0:
		return 0
	if oathbound:
		return max_hp
	var def := get_def(mode, false)
	var regen_pct: float = float(def["boss_death_regen"])
	if regen_pct <= 0.0:
		return current_hp
	return mini(max_hp, current_hp + int(ceil(float(max_hp) * regen_pct)))
