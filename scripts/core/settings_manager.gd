class_name SettingsManager
extends RefCounted

## Persistent user settings stored in user://settings.json independently of character saves.
## Covers Difficulty, Oathbound, Camera (Perspective/Ortho, Zoom, Occlusion, Shake),
## Controls (PC / Mobile Arcade / Dual-Stick, Touch HUD), Audio, and Display/Accessibility.

signal changed(key: String, value)

const DEFAULT_PATH: String = "user://settings.json"

var data: Dictionary = {}


func _init() -> void:
	reset_defaults(false)


func reset_defaults(emit_all: bool = true) -> void:
	var is_mobile := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	data = {
		"difficulty": "medium",
		"oathbound": false,
		"camera_projection": "perspective", # "perspective" | "orthographic"
		"camera_zoom_enabled": true,
		"camera_zoom_distance": 1.0, # clamped 0.65..1.55
		"occlusion_mode": "fade", # "off" | "cutaway" | "fade"
		"screen_shake": true,
		"control_mode": "arcade" if is_mobile else "pc", # "pc" | "arcade" | "dual_stick"
		"touch_hud_override": "auto", # "auto" | "on" | "off"
		"touch_opacity": 0.82,
		"touch_scale": 1.0,
		"vol_master": 0.90,
		"vol_music": 0.65,
		"vol_sfx": 0.85,
		"vol_ambient": 0.55,
		"damage_numbers": true,
		"damage_number_scale": 1.0,
		"font_scale": 1.0,
		"fog_quality": "high", # "low" | "high"
		"fps_cap": 60, # 30 | 60
	}
	if emit_all:
		for k in data.keys():
			changed.emit(k, data[k])


func get_val(key: String, fallback = null):
	return data.get(key, fallback)


func set_val(key: String, value) -> void:
	match key:
		"difficulty":
			value = value if value in ["easy", "medium", "hard"] else "medium"
		"camera_projection":
			value = value if value in ["perspective", "orthographic"] else "perspective"
		"camera_zoom_distance":
			value = clampf(float(value), 0.65, 1.55)
		"occlusion_mode":
			value = value if value in ["off", "cutaway", "fade"] else "fade"
		"control_mode":
			value = value if value in ["pc", "arcade", "dual_stick"] else "pc"
		"touch_hud_override":
			value = value if value in ["auto", "on", "off"] else "auto"
		"touch_opacity":
			value = clampf(float(value), 0.35, 1.0)
		"touch_scale":
			value = clampf(float(value), 0.75, 1.35)
		"damage_number_scale":
			value = clampf(float(value), 0.75, 1.40)
		"font_scale":
			value = clampf(float(value), 0.85, 1.40)
		"vol_master", "vol_music", "vol_sfx", "vol_ambient":
			value = clampf(float(value), 0.0, 1.0)
		"fps_cap":
			value = 30 if int(value) <= 30 else 60
		"fog_quality":
			value = value if value in ["low", "high"] else "high"
	data[key] = value
	changed.emit(key, value)


static func is_touch_device() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return true
	if DisplayServer.get_name() == "headless":
		return false
	return DisplayServer.is_touchscreen_available()


func should_show_touch_hud() -> bool:
	var ov := String(data.get("touch_hud_override", "auto"))
	if ov == "on":
		return true
	if ov == "off":
		return false
	return is_touch_device() or String(data.get("control_mode", "pc")) != "pc"


func save_to_disk(path: String = DEFAULT_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


func load_from_disk(path: String = DEFAULT_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if not f:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return false
	for k in parsed.keys():
		if data.has(k):
			set_val(String(k), parsed[k])
	return true
