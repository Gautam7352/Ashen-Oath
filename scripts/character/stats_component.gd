class_name StatsComponent
extends RefCounted

## Aggregates stats using deterministic Flat -> Additive% -> Multiplicative% ordering.

var _base_stats: Dictionary = {
	"focus": 0.0,
	"agility": 0.0,
	"vitality": 0.0,
	"damage_pct": 0.0,
}
var _modifiers: Array[Dictionary] = []
var _cache: Dictionary = {}
var _dirty: bool = true


func set_base(stat_name: String, value: float) -> void:
	_base_stats[stat_name] = value
	_dirty = true


func add_modifier(source_id: String, stat_name: String, op: String, value: float) -> void:
	_modifiers.append({
		"source": source_id,
		"stat": stat_name,
		"op": op, # "flat", "add_pct", "mult"
		"value": value,
	})
	_dirty = true


func remove_source(source_id: String) -> void:
	_modifiers = _modifiers.filter(func(m: Dictionary) -> bool: return m["source"] != source_id)
	_dirty = true


func get_stat(stat_name: String) -> float:
	if _dirty:
		_recompute()
	return float(_cache.get(stat_name, _base_stats.get(stat_name, 0.0)))


func get_damage_pct() -> float:
	return maxf(-0.90, get_stat("damage_pct"))


func get_spell_power_bonus() -> float:
	return maxf(0.0, get_stat("focus") * 0.025)


func get_cooldown_reduction(max_cap: float = 0.35) -> float:
	return clampf(get_stat("focus") * 0.012, 0.0, max_cap)


func get_attack_speed_bonus(max_cap: float = 0.35) -> float:
	return clampf(get_stat("agility") * 0.012, 0.0, max_cap)


func get_crit_chance_capped(max_cap: float = 0.75) -> float:
	return clampf(get_stat("crit_chance"), 0.0, max_cap)


func get_vitality_hp_bonus() -> float:
	return maxf(0.0, get_stat("vitality") * 6.0)


func _recompute() -> void:
	_cache.clear()
	var flats: Dictionary = {}
	var add_pcts: Dictionary = {}
	var mults: Dictionary = {}

	for key in _base_stats.keys():
		flats[key] = float(_base_stats[key])

	for mod in _modifiers:
		var stat_name: String = mod["stat"]
		var op: String = mod["op"]
		var val: float = float(mod["value"])
		if op == "flat":
			flats[stat_name] = float(flats.get(stat_name, 0.0)) + val
		elif op == "add_pct":
			add_pcts[stat_name] = float(add_pcts.get(stat_name, 0.0)) + val
		elif op == "mult":
			mults[stat_name] = float(mults.get(stat_name, 1.0)) * val

	var all_keys: Dictionary = {}
	for k in flats.keys():
		all_keys[k] = true
	for k in add_pcts.keys():
		all_keys[k] = true
	for k in mults.keys():
		all_keys[k] = true

	for k in all_keys.keys():
		var flat_val: float = float(flats.get(k, 0.0))
		var add_val: float = float(add_pcts.get(k, 0.0))
		var mult_val: float = float(mults.get(k, 1.0))
		_cache[k] = flat_val * (1.0 + add_val) * mult_val

	_dirty = false
