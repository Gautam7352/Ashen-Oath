class_name SettingsModal
extends VBoxContainer

## Pause & Settings Modal ([Esc] / HUD Gear icon):
## Covers Difficulty (Easy/Medium/Hard + Oathbound), Camera (Perspective/Orthographic,
## Zoom enable/fixed, Wall Occlusion Off/Cutaway/Fade, Screen Shake), Controls (PC / Arcade /
## Dual-Stick, Touch opacity/scale, Legend), Audio sliders, Display/Accessibility, and Pause actions.

signal resume_requested()
signal save_requested()
signal quit_to_title_requested()
signal settings_changed()

const DifficultyConfigScript := preload("res://scripts/core/difficulty_config.gd")
const ThemeFactoryScript := preload("res://scripts/ui/theme_factory.gd")

var _settings
var _in_title: bool = false
var _active_tab: int = 0


func build(settings_ref, in_title: bool = false) -> void:
	_settings = settings_ref
	_in_title = in_title
	for c in get_children():
		c.queue_free()

	var btn_h := _touch_btn_height(36)
	if not _in_title:
		var acts := HBoxContainer.new()
		acts.add_theme_constant_override("separation", 10)
		var rb := Button.new()
		rb.text = "Resume"
		rb.custom_minimum_size = Vector2(0, btn_h)
		rb.pressed.connect(func() -> void: resume_requested.emit())
		acts.add_child(rb)
		var sb := Button.new()
		sb.text = "Save Now"
		sb.custom_minimum_size = Vector2(0, btn_h)
		sb.pressed.connect(func() -> void: save_requested.emit())
		acts.add_child(sb)
		var qb := Button.new()
		qb.text = "Quit to Title"
		qb.custom_minimum_size = Vector2(0, btn_h)
		qb.pressed.connect(func() -> void: quit_to_title_requested.emit())
		acts.add_child(qb)
		add_child(acts)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size = Vector2(0, 360)
	add_child(tabs)

	tabs.add_child(_build_difficulty_tab())
	tabs.add_child(_build_camera_tab())
	tabs.add_child(_build_controls_tab())
	tabs.add_child(_build_audio_tab())
	tabs.add_child(_build_display_tab())
	if tabs.get_tab_count() > 0:
		tabs.current_tab = clampi(_active_tab, 0, tabs.get_tab_count() - 1)
	tabs.tab_changed.connect(func(idx: int) -> void:
		_active_tab = idx
	)


func _is_touch_active() -> bool:
	if _settings != null:
		if _settings.has_method("should_show_touch_hud") and bool(_settings.should_show_touch_hud()):
			return true
		if String(_settings.get_val("control_mode", "pc")) != "pc":
			return true
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


func _touch_btn_height(desktop_h: int = 34) -> int:
	return 46 if _is_touch_active() else desktop_h


func _section(title: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = title
	v.add_theme_constant_override("separation", 10 if _is_touch_active() else 8)
	return v


func _build_difficulty_tab() -> VBoxContainer:
	var v := _section("Difficulty")
	var cur := String(_settings.get_val("difficulty", "medium"))
	var desc_lbl := Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.text = String(DifficultyConfigScript.get_def(cur)["desc"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var btn_h := _touch_btn_height(36)
	for m in DifficultyConfigScript.MODES:
		var b := Button.new()
		var d: Dictionary = DifficultyConfigScript.DEFS[m]
		b.text = "%s (%s)" % [d["label"], d["subtitle"]]
		b.custom_minimum_size = Vector2(0, btn_h)
		b.toggle_mode = true
		b.button_pressed = (cur == m)
		var mode_id: String = m
		b.pressed.connect(func() -> void:
			_settings.set_val("difficulty", mode_id)
			_settings.save_to_disk()
			settings_changed.emit()
			build(_settings, _in_title)
		)
		row.add_child(b)
	v.add_child(row)
	v.add_child(desc_lbl)

	var ob := CheckButton.new()
	ob.text = "Oathbound Challenge (Full world reset on death + bonus Unique/Set loot & XP/Gold)"
	ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ob.custom_minimum_size = Vector2(0, 44 if _is_touch_active() else 0)
	ob.button_pressed = bool(_settings.get_val("oathbound", false))
	ob.toggled.connect(func(on: bool) -> void:
		_settings.set_val("oathbound", on)
		_settings.save_to_disk()
		settings_changed.emit()
	)
	v.add_child(ob)
	return v


func _build_camera_tab() -> VBoxContainer:
	var v := _section("Camera")
	v.add_child(_option_row("Projection", "camera_projection", [["Perspective", "perspective"], ["Orthographic", "orthographic"]]))
	var zoom_lbl := "Enable Pinch Zoom (0.65x - 1.55x)" if _is_touch_active() else "Enable Scroll / Pinch Zoom (0.65x - 1.55x)"
	v.add_child(_toggle_row(zoom_lbl, "camera_zoom_enabled"))
	v.add_child(_slider_row("Zoom Distance", "camera_zoom_distance", 0.65, 1.55, 0.05))
	v.add_child(_option_row("Wall / Pillar Occlusion", "occlusion_mode", [["Fade", "fade"], ["Cutaway", "cutaway"], ["Off", "off"]]))
	v.add_child(_toggle_row("Screen Shake & Zoom Punch", "screen_shake"))
	return v


func _build_controls_tab() -> VBoxContainer:
	var v := _section("Controls")
	v.add_child(_option_row("Control Scheme", "control_mode", [["PC (WASD + Mouse)", "pc"], ["Mobile Arcade", "arcade"], ["Mobile Dual-Stick", "dual_stick"]]))
	v.add_child(_option_row("Touch HUD Overlay", "touch_hud_override", [["Auto", "auto"], ["On", "on"], ["Off", "off"]]))
	v.add_child(_slider_row("Touch Opacity", "touch_opacity", 0.35, 1.0, 0.05))
	v.add_child(_slider_row("Touch Scale", "touch_scale", 0.75, 1.35, 0.05))
	var leg := Label.new()
	leg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	leg.modulate = Color(0.84, 0.86, 0.92)
	var cmode := String(_settings.get_val("control_mode", "pc"))
	if cmode != "pc":
		var mode_desc := "Arcade: Left stick moves & auto-faces." if cmode == "arcade" else "Dual-Stick: Left stick moves, right side aims."
		leg.text = "Touch Controls (%s)\nHold ATK: Combo/Spin | ROLL: Dodge | POT: Heal | HAND: Interact/Takedown | S1-S4: Skills | Pinch: Zoom\nNo target lock-on and no native gamepad support." % mode_desc
	else:
		leg.text = "PC: WASD/Arrows Move | LMB/J Tap Combo & Hold (0.42s) Spin | Space Roll | Tab Swap A/B | Q Potion | E Hand/Takedown | 1-4 Skills | C/I/J/M Modals | T Touch Toggle | Esc Pause\nStrict Shadowborn: No target lock-on and no native gamepad support."
	v.add_child(leg)
	return v


func _build_audio_tab() -> VBoxContainer:
	var v := _section("Audio")
	v.add_child(_slider_row("Master Volume", "vol_master", 0.0, 1.0, 0.05))
	v.add_child(_slider_row("Music Volume", "vol_music", 0.0, 1.0, 0.05))
	v.add_child(_slider_row("SFX Volume", "vol_sfx", 0.0, 1.0, 0.05))
	v.add_child(_slider_row("Ambient Volume", "vol_ambient", 0.0, 1.0, 0.05))
	return v


func _build_display_tab() -> VBoxContainer:
	var v := _section("Display")
	v.add_child(_toggle_row("Floating Damage Numbers", "damage_numbers"))
	v.add_child(_slider_row("Damage Number Scale", "damage_number_scale", 0.75, 1.40, 0.05))
	v.add_child(_slider_row("UI Font Scale", "font_scale", 0.80, 1.35, 0.05))
	v.add_child(_option_row("Fog Quality", "fog_quality", [["High", "high"], ["Low", "low"]]))
	v.add_child(_option_row("FPS Cap", "fps_cap", [["60 FPS", 60], ["30 FPS", 30]]))
	return v


func _toggle_row(label_txt: String, key: String) -> CheckButton:
	var cb := CheckButton.new()
	cb.text = label_txt
	cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb.custom_minimum_size = Vector2(0, 44 if _is_touch_active() else 0)
	cb.button_pressed = bool(_settings.get_val(key, false))
	cb.toggled.connect(func(on: bool) -> void:
		_settings.set_val(key, on)
		_settings.save_to_disk()
		settings_changed.emit()
	)
	return cb


func _option_row(label_txt: String, key: String, pairs: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(200, 44 if _is_touch_active() else 34)
	var cur = _settings.get_val(key)
	for i in range(pairs.size()):
		ob.add_item(String(pairs[i][0]))
		ob.set_item_metadata(i, pairs[i][1])
		if pairs[i][1] == cur:
			ob.select(i)
	ob.item_selected.connect(func(idx: int) -> void:
		_settings.set_val(key, ob.get_item_metadata(idx))
		_settings.save_to_disk()
		settings_changed.emit()
		if key == "control_mode" or key == "touch_hud_override":
			build(_settings, _in_title)
	)
	row.add_child(ob)
	return row


func _slider_row(label_txt: String, key: String, mn: float, mx: float, step: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(180, 0)
	row.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step
	sl.value = float(_settings.get_val(key, mn))
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(140, 44 if _is_touch_active() else 28)
	var val_lbl := Label.new()
	val_lbl.text = "%.2f" % sl.value
	val_lbl.custom_minimum_size = Vector2(46, 0)
	sl.value_changed.connect(func(nv: float) -> void:
		val_lbl.text = "%.2f" % nv
		_settings.set_val(key, nv)
		_settings.save_to_disk()
		settings_changed.emit()
	)
	row.add_child(sl)
	row.add_child(val_lbl)
	return row
