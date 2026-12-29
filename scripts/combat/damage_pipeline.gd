class_name DamagePipeline
extends RefCounted

## Pure, deterministic damage calculation pipeline matching docs/technical-architecture.md.
## Safe to execute in headless unit tests without a SceneTree.


static func get_type_multiplier(damage_type: String, resistances: Dictionary, is_spectral: bool = false) -> float:
	if is_spectral:
		if damage_type == "ethereal":
			return 1.25
		if damage_type != "psychic":
			return 0.20

	var res: float = float(resistances.get(damage_type, 0.0))
	return maxf(0.10, 1.0 - res)


static func calculate_hit(
	weapon_base: float,
	skill_flat: float,
	skill_power_ratio: float,
	primary_attr_bonus: float,
	is_crit: bool,
	bonus_crit_dmg: float,
	damage_type: String,
	target_armor: float,
	target_resistances: Dictionary = {},
	is_target_spectral: bool = false,
	life_drain_pct: float = 0.0
) -> Dictionary:
	var raw_damage: float = (weapon_base + skill_flat) * skill_power_ratio * (1.0 + primary_attr_bonus)
	var crit_mult: float = (1.5 + bonus_crit_dmg) if is_crit else 1.0
	var type_mult: float = get_type_multiplier(damage_type, target_resistances, is_target_spectral)
	var armor_mit: float = 1.0 if damage_type == "psychic" else 100.0 / (100.0 + maxf(0.0, target_armor))

	var final_damage: int = maxi(1, int(round(raw_damage * crit_mult * type_mult * armor_mit)))
	var heal_on_hit: float = float(final_damage) * (maxf(0.0, life_drain_pct) / 100.0)

	return {
		"raw_damage": raw_damage,
		"crit_mult": crit_mult,
		"type_mult": type_mult,
		"armor_mit": armor_mit,
		"final_damage": final_damage,
		"heal_on_hit": heal_on_hit,
		"damage_type": damage_type,
		"is_crit": is_crit,
		"is_resisted": type_mult < 0.75,
		"is_effective": type_mult > 1.10,
	}


static func xp_to_next_level(level: int) -> int:
	var safe_level: int = maxi(1, level)
	return int(round(100.0 * pow(float(safe_level), 1.75)))
