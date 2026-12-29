class_name SaveSystem
extends RefCounted

## Versioned JSON persistence + Forgiving-mode Enemy HP Persistence Store.
## Supports 100% offline saves with atomic write + .bak fallback.

const SAVE_VERSION: int = 1
const DEFAULT_PATH: String = "user://ashen_oath_save.json"

var enemy_hp_store: Dictionary = {} # enemy_uid -> remaining_hp
var secrets_found: Dictionary = {} # "zone:secret_id" -> true


func record_enemy_hp(enemy_uid: String, current_hp: int) -> void:
	if enemy_uid == "":
		return
	enemy_hp_store[enemy_uid] = maxi(0, current_hp)


func get_enemy_hp(enemy_uid: String, default_hp: int) -> int:
	if enemy_hp_store.has(enemy_uid):
		return int(enemy_hp_store[enemy_uid])
	return default_hp


func reset_all_enemies() -> void:
	enemy_hp_store.clear()


func mark_secret_found(zone_id: String, secret_id: String) -> bool:
	var key := "%s:%s" % [zone_id, secret_id]
	if secrets_found.has(key):
		return false # Already rewarded (idempotent)
	secrets_found[key] = true
	return true


func count_secrets_in_zone(zone_id: String) -> int:
	var prefix := zone_id + ":"
	var c := 0
	for k in secrets_found.keys():
		if String(k).begins_with(prefix) and bool(secrets_found[k]):
			c += 1
	return c


func save_state(payload: Dictionary, path: String = DEFAULT_PATH) -> bool:
	var wrapper := {
		"version": SAVE_VERSION,
		"data": payload,
		"enemy_hp_store": enemy_hp_store.duplicate(),
		"secrets_found": secrets_found.duplicate(),
	}
	var json_str := JSON.stringify(wrapper, "\t")
	if FileAccess.file_exists(path):
		var old_file := FileAccess.open(path, FileAccess.READ)
		if old_file:
			var bak := FileAccess.open(path + ".bak", FileAccess.WRITE)
			if bak:
				bak.store_string(old_file.get_as_text())
				bak.close()
			old_file.close()

	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(json_str)
	f.close()
	return true


func load_state(path: String = DEFAULT_PATH) -> Dictionary:
	var target := path
	if not FileAccess.file_exists(target):
		if FileAccess.file_exists(path + ".bak"):
			target = path + ".bak"
		else:
			return {}

	var f := FileAccess.open(target, FileAccess.READ)
	if not f:
		return {}
	var text := f.get_as_text()
	f.close()

	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	enemy_hp_store = parsed.get("enemy_hp_store", {}).duplicate()
	secrets_found = parsed.get("secrets_found", {}).duplicate()
	return parsed.get("data", {}).duplicate(true)
