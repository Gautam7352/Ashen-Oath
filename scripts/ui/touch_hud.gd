class_name TouchHUD
extends Control

## Full multi-touch Mobile HUD mirroring Shadowborn's Arcade & Dual-Stick schemes:
## - Left side: floating dynamic virtual joystick (appears where left thumb lands)
## - Right side (Arcade): large ATK button with radial hold-charge fill ring (0.42s spin cleave)
## - Right side (Dual-Stick): dynamic right aim/fire joystick (fires continuously past deadzone)
## - Arc buttons: ROLL (fixed to real dodge!), SWAP, POTION, contextual HAND/TAKEDOWN, 4 Skills.

signal attack_pressed()
signal attack_released()
signal dodge_pressed()
signal swap_pressed()
signal potion_pressed()
signal interact_pressed()
signal skill_pressed(slot_idx: int)
signal move_vector_changed(vec: Vector2)
signal aim_vector_changed(vec: Vector2)

const STICK_RADIUS := 66.0
const AIM_STICK_RADIUS := 54.0
const STICK_DEADZONE := 0.12

var control_mode: String = "arcade" # "arcade" | "dual_stick"
var charge_ratio: float = 0.0
var context_active: bool = false
var skill_cooldown_ratios: Array[float] = [0.0, 0.0, 0.0, 0.0]

var _move_finger: int = -1
var _move_origin: Vector2 = Vector2.ZERO
var _move_vec: Vector2 = Vector2.ZERO

var _aim_finger: int = -1
var _aim_origin: Vector2 = Vector2.ZERO
var _aim_vec: Vector2 = Vector2.ZERO

var _atk_finger: int = -1
var _atk_held: bool = false

var _ui_scale: float = 1.0
var _safe_left: float = 0.0
var _safe_top: float = 0.0
var _safe_right: float = 0.0
var _safe_bottom: float = 0.0

var _atk_btn: Button
var _roll_btn: Button
var _swap_btn: Button
var _potion_btn: Button
var _hand_btn: Button
var _skill_btns: Array[Button] = []
var _skill_overlays: Array[Control] = []
var _skill_style_specs: Array[Dictionary] = []
var _skill_slot_data: Array = []
var _btn_layout_specs: Array[Dictionary] = []
var _swap_style_normal: StyleBoxFlat
var _swap_style_pressed: StyleBoxFlat
var _charge_ring: Control
var _stick_canvas: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_apply_layout()
	set_control_mode(control_mode)
	call_deferred("_apply_layout")


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not visible:
			reset_touches()
	elif what == NOTIFICATION_RESIZED:
		if _btn_layout_specs.size() > 0:
			_apply_layout()
		if _stick_canvas:
			_stick_canvas.queue_redraw()


func reset_touches() -> void:
	_move_finger = -1
	_move_origin = Vector2.ZERO
	_move_vec = Vector2.ZERO
	move_vector_changed.emit(Vector2.ZERO)

	_aim_finger = -1
	_aim_origin = Vector2.ZERO
	_aim_vec = Vector2.ZERO
	aim_vector_changed.emit(Vector2.ZERO)

	_atk_finger = -1
	_release_atk_if_held()

	if _stick_canvas:
		_stick_canvas.queue_redraw()


func _release_atk_if_held() -> void:
	if _atk_held:
		_atk_held = false
		attack_released.emit()


func set_control_mode(m: String) -> void:
	control_mode = m if m in ["arcade", "dual_stick"] else "arcade"
	if _atk_btn:
		_atk_btn.visible = (control_mode == "arcade")
	if _charge_ring:
		_charge_ring.visible = (control_mode == "arcade")
	if control_mode != "arcade":
		_atk_finger = -1
		_release_atk_if_held()
	if control_mode != "dual_stick" and _aim_finger != -1:
		_aim_finger = -1
		_aim_vec = Vector2.ZERO
		aim_vector_changed.emit(Vector2.ZERO)
	if _stick_canvas:
		_stick_canvas.queue_redraw()


func set_charge_ratio(r: float) -> void:
	charge_ratio = clampf(r, 0.0, 1.0)
	if _charge_ring:
		_charge_ring.queue_redraw()


func set_context_active(active: bool, is_takedown: bool = false) -> void:
	context_active = active
	if _hand_btn:
		_hand_btn.modulate = Color(1.0, 0.86, 0.25, 1.0) if is_takedown else (Color(0.45, 0.92, 0.65, 1.0) if active else Color(0.85, 0.85, 0.9, 0.65))
		_hand_btn.text = "FIN" if is_takedown else "HAND"


func apply_appearance(opacity_val: float, scale_val: float) -> void:
	modulate.a = clampf(opacity_val, 0.35, 1.0)
	pivot_offset = Vector2.ZERO
	scale = Vector2.ONE
	_ui_scale = clampf(scale_val, 0.75, 1.35)
	_apply_layout()


func set_safe_insets(left: float, top: float, right: float, bottom: float) -> void:
	_safe_left = maxf(0.0, left)
	_safe_top = maxf(0.0, top)
	_safe_right = maxf(0.0, right)
	_safe_bottom = maxf(0.0, bottom)
	_apply_layout()


func update_action_badges(pot_charges: int, is_ethereal: bool) -> void:
	if _potion_btn and is_instance_valid(_potion_btn):
		var p := maxi(0, pot_charges)
		_potion_btn.text = "POT\n%d" % p
		_potion_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if p > 0 else Color(0.75, 0.75, 0.78, 0.62)
	if _swap_btn and is_instance_valid(_swap_btn):
		_swap_btn.text = "ETH" if is_ethereal else "PHYS"
		var bg := Color(0.28, 0.14, 0.42, 0.94) if is_ethereal else Color(0.18, 0.21, 0.28, 0.94)
		var border := Color(0.80, 0.50, 1.0, 1.0) if is_ethereal else Color(0.90, 0.82, 0.62, 1.0)
		if _swap_style_normal:
			_swap_style_normal.bg_color = bg
			_swap_style_normal.border_color = border
		if _swap_style_pressed:
			_swap_style_pressed.bg_color = bg.lightened(0.18)
			_swap_style_pressed.border_color = border


func update_skill_slots(slots: Array) -> void:
	_skill_slot_data = slots.duplicate()
	if _skill_btns.is_empty():
		return
	var use_fallback := slots.is_empty()
	for i in range(_skill_btns.size()):
		var sb := _skill_btns[i]
		var is_empty_slot := false
		if use_fallback:
			sb.text = "S%d" % (i + 1)
			sb.modulate = Color(1.0, 1.0, 1.0, 1.0)
			skill_cooldown_ratios[i] = 0.0
		elif i < slots.size() and slots[i] is Dictionary:
			var entry: Dictionary = slots[i]
			var is_empty := bool(entry.get("empty", false))
			var raw_name := String(entry.get("name", ""))
			if is_empty or raw_name.strip_edges().is_empty():
				is_empty_slot = true
				sb.text = "—"
				sb.modulate = Color(0.92, 0.90, 0.86, 0.88)
				skill_cooldown_ratios[i] = 0.0
			else:
				var cd := clampf(float(entry.get("cd_ratio", 0.0)), 0.0, 1.0)
				var mana_ok := bool(entry.get("mana_ok", true))
				sb.text = _format_skill_label(raw_name)
				skill_cooldown_ratios[i] = cd
				if cd > 0.005:
					sb.modulate = Color(0.62, 0.62, 0.68, 0.88)
				elif not mana_ok:
					sb.modulate = Color(0.55, 0.62, 0.90, 0.82)
				else:
					sb.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			is_empty_slot = true
			sb.text = "—"
			sb.modulate = Color(0.92, 0.90, 0.86, 0.88)
			skill_cooldown_ratios[i] = 0.0
		if i < _skill_style_specs.size():
			var st: Dictionary = _skill_style_specs[i]
			var sn: StyleBoxFlat = st["normal"]
			var sp: StyleBoxFlat = st["pressed"]
			var bg_col := Color(0.16, 0.17, 0.25, 0.86) if is_empty_slot else Color(0.10, 0.11, 0.19, 0.92)
			var bd_col := Color(0.76, 0.66, 0.42, 0.80) if is_empty_slot else Color(0.86, 0.68, 0.30, 1.0)
			if sn:
				sn.bg_color = bg_col
				sn.border_color = bd_col
			if sp:
				sp.bg_color = bg_col.lightened(0.18)
				sp.border_color = bd_col
		if i < _skill_overlays.size() and is_instance_valid(_skill_overlays[i]):
			_skill_overlays[i].queue_redraw()


static func _format_skill_label(raw_name: String) -> String:
	var trimmed := raw_name.strip_edges()
	if trimmed.is_empty():
		return "—"
	var parts := trimmed.split(" ", false)
	var first_word := String(parts[0]) if parts.size() > 0 else trimmed
	if first_word.length() > 7:
		return first_word.substr(0, 6) + "."
	return first_word


static func _apply_radial_deadzone(raw: Vector2, deadzone: float = STICK_DEADZONE) -> Vector2:
	var mag := raw.length()
	if mag <= deadzone:
		return Vector2.ZERO
	var rescaled := clampf((mag - deadzone) / (1.0 - deadzone), 0.0, 1.0)
	return (raw / mag) * rescaled


func _get_effective_cluster_scale() -> float:
	var s := _ui_scale
	if size.y > 0.0:
		var avail_h := maxf(180.0, size.y - _safe_top - _safe_bottom - 12.0)
		s = minf(s, avail_h / 320.0)
	if size.x > 0.0:
		var avail_half_w := maxf(180.0, size.x * 0.5 - _safe_right - 12.0)
		s = minf(s, avail_half_w / 332.0)
	return clampf(s, 0.65, 1.35)


func _apply_layout() -> void:
	var s := _get_effective_cluster_scale()
	for spec in _btn_layout_specs:
		var btn: Button = spec["btn"]
		if not is_instance_valid(btn):
			continue
		var base_off: Vector2 = spec["offset"]
		var base_size: Vector2 = spec["size"]
		var base_font: int = int(spec["font_size"])
		var scaled_size := base_size * s
		var scaled_off := base_off * s - Vector2(_safe_right, _safe_bottom)
		btn.anchor_left = 1.0
		btn.anchor_top = 1.0
		btn.anchor_right = 1.0
		btn.anchor_bottom = 1.0
		btn.offset_left = scaled_off.x
		btn.offset_top = scaled_off.y
		btn.offset_right = scaled_off.x + scaled_size.x
		btn.offset_bottom = scaled_off.y + scaled_size.y
		btn.add_theme_font_size_override("font_size", maxi(11, int(round(float(base_font) * s))))
		var cr := int(round(scaled_size.x * 0.5))
		var sb_normal: StyleBoxFlat = spec["style_normal"]
		var sb_pressed: StyleBoxFlat = spec["style_pressed"]
		if sb_normal:
			sb_normal.set_corner_radius_all(cr)
		if sb_pressed:
			sb_pressed.set_corner_radius_all(cr)

	if _charge_ring and is_instance_valid(_charge_ring):
		var cr_off := Vector2(-142.0, -148.0) * s - Vector2(_safe_right, _safe_bottom)
		var cr_size := Vector2(116.0, 116.0) * s
		_charge_ring.anchor_left = 1.0
		_charge_ring.anchor_top = 1.0
		_charge_ring.anchor_right = 1.0
		_charge_ring.anchor_bottom = 1.0
		_charge_ring.offset_left = cr_off.x
		_charge_ring.offset_top = cr_off.y
		_charge_ring.offset_right = cr_off.x + cr_size.x
		_charge_ring.offset_bottom = cr_off.y + cr_size.y
		_charge_ring.queue_redraw()

	for ov in _skill_overlays:
		if is_instance_valid(ov):
			ov.queue_redraw()

	if _stick_canvas and is_instance_valid(_stick_canvas):
		_stick_canvas.queue_redraw()


func _build_ui() -> void:
	_btn_layout_specs.clear()
	_skill_btns.clear()
	_skill_overlays.clear()
	_skill_style_specs.clear()

	_stick_canvas = Control.new()
	_stick_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stick_canvas.offset_left = 0.0
	_stick_canvas.offset_top = 0.0
	_stick_canvas.offset_right = 0.0
	_stick_canvas.offset_bottom = 0.0
	_stick_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_canvas.draw.connect(_draw_sticks)
	add_child(_stick_canvas)

	_atk_btn = _make_circle_btn("ATK", Vector2(-132, -138), Vector2(96, 96), Color(0.68, 0.18, 0.22, 0.92), Color(0.95, 0.76, 0.30), 16)
	_atk_btn.button_down.connect(func() -> void:
		_atk_held = true
		attack_pressed.emit()
	)
	_atk_btn.button_up.connect(func() -> void:
		_atk_finger = -1
		_release_atk_if_held()
	)
	_atk_btn.mouse_exited.connect(func() -> void:
		if _atk_finger == -1:
			_release_atk_if_held()
	)
	add_child(_atk_btn)

	_charge_ring = Control.new()
	_charge_ring.anchor_left = 1.0
	_charge_ring.anchor_top = 1.0
	_charge_ring.offset_left = -142
	_charge_ring.offset_top = -148
	_charge_ring.offset_right = -26
	_charge_ring.offset_bottom = -32
	_charge_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charge_ring.draw.connect(_draw_charge_ring)
	add_child(_charge_ring)

	_roll_btn = _make_circle_btn("ROLL", Vector2(-236, -110), Vector2(72, 72), Color(0.14, 0.20, 0.34, 0.92), Color(0.76, 0.84, 0.98), 14)
	_roll_btn.pressed.connect(func() -> void: dodge_pressed.emit())
	add_child(_roll_btn)

	_hand_btn = _make_circle_btn("HAND", Vector2(-218, -206), Vector2(64, 64), Color(0.12, 0.22, 0.18, 0.90), Color(0.45, 0.88, 0.62), 13)
	_hand_btn.pressed.connect(func() -> void: interact_pressed.emit())
	add_child(_hand_btn)

	_swap_btn = _make_circle_btn("PHYS", Vector2(-128, -238), Vector2(60, 60), Color(0.18, 0.21, 0.28, 0.94), Color(0.90, 0.82, 0.62), 12, 2.0)
	_swap_style_normal = _swap_btn.get_theme_stylebox("normal") as StyleBoxFlat
	_swap_style_pressed = _swap_btn.get_theme_stylebox("pressed") as StyleBoxFlat
	_swap_btn.pressed.connect(func() -> void: swap_pressed.emit())
	add_child(_swap_btn)

	_potion_btn = _make_circle_btn("POT\n3", Vector2(-320, -104), Vector2(60, 60), Color(0.12, 0.28, 0.16, 0.92), Color(0.35, 0.95, 0.48), 12, 2.0)
	_potion_btn.pressed.connect(func() -> void: potion_pressed.emit())
	add_child(_potion_btn)

	var offsets := [
		Vector2(-304, -184),
		Vector2(-268, -268),
		Vector2(-190, -296),
		Vector2(-100, -314),
	]
	for i in range(4):
		var sb := _make_circle_btn("S%d" % (i + 1), offsets[i], Vector2(56, 56), Color(0.10, 0.11, 0.19, 0.92), Color(0.86, 0.68, 0.30), 12, 2.0)
		_skill_style_specs.append({
			"normal": sb.get_theme_stylebox("normal") as StyleBoxFlat,
			"pressed": sb.get_theme_stylebox("pressed") as StyleBoxFlat,
		})
		sb.clip_contents = false
		var idx := i
		sb.pressed.connect(func() -> void: skill_pressed.emit(idx))
		var overlay := Control.new()
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.offset_left = 0.0
		overlay.offset_top = 0.0
		overlay.offset_right = 0.0
		overlay.offset_bottom = 0.0
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.draw.connect(func() -> void: _draw_skill_cd_overlay(overlay, idx))
		sb.add_child(overlay)
		add_child(sb)
		_skill_btns.append(sb)
		_skill_overlays.append(overlay)

	if not _skill_slot_data.is_empty():
		update_skill_slots(_skill_slot_data)


func _make_circle_btn(lbl: String, pos_off: Vector2, btn_size: Vector2, bg: Color, border: Color, font_sz: int = 13, h_pad: float = -1.0) -> Button:
	var b := Button.new()
	b.text = lbl
	b.focus_mode = Control.FOCUS_NONE
	b.anchor_left = 1.0
	b.anchor_top = 1.0
	b.offset_left = pos_off.x
	b.offset_top = pos_off.y
	b.offset_right = pos_off.x + btn_size.x
	b.offset_bottom = pos_off.y + btn_size.y
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(btn_size.x * 0.5))
	if h_pad >= 0.0:
		sb.content_margin_left = h_pad
		sb.content_margin_right = h_pad
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
	b.add_theme_stylebox_override("normal", sb)
	var sp: StyleBoxFlat = sb.duplicate()
	sp.bg_color = bg.lightened(0.18)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_stylebox_override("hover", sp)
	b.add_theme_font_size_override("font_size", font_sz)
	_btn_layout_specs.append({
		"btn": b,
		"offset": pos_off,
		"size": btn_size,
		"font_size": font_sz,
		"style_normal": sb,
		"style_pressed": sp,
	})
	return b


func _btn_contains_point(btn: Button, global_pt: Vector2, pad: float = 6.0) -> bool:
	if btn == null or not is_instance_valid(btn) or not btn.visible:
		return false
	return btn.get_global_rect().grow(pad).has_point(global_pt)


func _is_point_over_right_button(global_pt: Vector2) -> bool:
	if _btn_contains_point(_atk_btn, global_pt) \
			or _btn_contains_point(_roll_btn, global_pt) \
			or _btn_contains_point(_swap_btn, global_pt) \
			or _btn_contains_point(_potion_btn, global_pt) \
			or _btn_contains_point(_hand_btn, global_pt):
		return true
	for sb in _skill_btns:
		if _btn_contains_point(sb, global_pt):
			return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or (get_tree() != null and get_tree().paused):
		return
	var half_w := size.x * 0.5
	var eff_radius := STICK_RADIUS * _get_effective_cluster_scale()
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < half_w and _move_finger == -1:
				_move_finger = event.index
				_move_origin = event.position
				_move_vec = Vector2.ZERO
			elif control_mode == "arcade" and _btn_contains_point(_atk_btn, event.position):
				_atk_finger = event.index
			elif control_mode == "dual_stick" and event.position.x >= half_w and _aim_finger == -1:
				if _is_point_over_right_button(event.position):
					return
				var right_margin := _safe_right + 160.0 * _get_effective_cluster_scale()
				if (event.position.y > size.y * 0.45 and event.position.x < size.x - right_margin) or event.position.y > size.y * 0.62:
					_aim_finger = event.index
					_aim_origin = event.position
					_aim_vec = Vector2.ZERO
		else:
			if event.index == _move_finger:
				_move_finger = -1
				_move_vec = Vector2.ZERO
				move_vector_changed.emit(Vector2.ZERO)
			elif event.index == _aim_finger:
				_aim_finger = -1
				_aim_vec = Vector2.ZERO
				aim_vector_changed.emit(Vector2.ZERO)
			elif event.index == _atk_finger:
				_atk_finger = -1
				_release_atk_if_held()
		_stick_canvas.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _move_finger:
			var delta: Vector2 = event.position - _move_origin
			_move_vec = (delta / eff_radius).limit_length(1.0)
			move_vector_changed.emit(_apply_radial_deadzone(_move_vec, STICK_DEADZONE))
			_stick_canvas.queue_redraw()
		elif event.index == _aim_finger:
			var aim_eff_r := AIM_STICK_RADIUS * _get_effective_cluster_scale()
			var delta: Vector2 = event.position - _aim_origin
			_aim_vec = (delta / aim_eff_r).limit_length(1.0)
			aim_vector_changed.emit(_aim_vec)
			_stick_canvas.queue_redraw()


func _draw_sticks() -> void:
	var s := _get_effective_cluster_scale()
	var r := STICK_RADIUS * s
	var knob_r := 24.0 * s
	var font := get_theme_font("font")
	if font == null:
		font = get_theme_default_font()
	var lbl_sz := maxi(10, int(round(11.0 * s)))

	var idle_x := clampf(_safe_left + 124.0 * s, r + 8.0, maxf(r + 8.0, size.x * 0.5 - r))
	var idle_y := clampf(size.y - _safe_bottom - 124.0 * s, _safe_top + r + 8.0, maxf(_safe_top + r + 8.0, size.y - r - 8.0))
	var idle_c := Vector2(idle_x, idle_y)
	var base_c := _move_origin if _move_finger != -1 else idle_c
	_stick_canvas.draw_arc(base_c, r, 0.0, TAU, 32, Color(0.78, 0.60, 0.26, 0.72 if _move_finger != -1 else 0.50), 2.5)
	_stick_canvas.draw_circle(base_c + _move_vec * r * 0.72, knob_r, Color(0.95, 0.80, 0.36, 0.74 if _move_finger != -1 else 0.44))
	if _move_finger == -1 and font:
		var m_pos := Vector2(base_c.x - r, base_c.y + float(lbl_sz) * 0.35)
		_stick_canvas.draw_string(font, m_pos + Vector2(1, 1), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, lbl_sz, Color(0.04, 0.04, 0.07, 0.75))
		_stick_canvas.draw_string(font, m_pos, "MOVE", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, lbl_sz, Color(0.98, 0.90, 0.62, 0.88))

	if control_mode == "dual_stick":
		var ar := AIM_STICK_RADIUS * s
		var r_knob := 19.0 * s
		var r_idle_x := clampf(size.x - _safe_right - 84.0 * s, size.x * 0.5 + ar, maxf(size.x * 0.5 + ar, size.x - ar - 8.0))
		var r_idle_y := clampf(size.y - _safe_bottom - 90.0 * s, _safe_top + ar + 8.0, maxf(_safe_top + ar + 8.0, size.y - ar - 8.0))
		var r_idle := Vector2(r_idle_x, r_idle_y)
		var r_base := _aim_origin if _aim_finger != -1 else r_idle
		_stick_canvas.draw_arc(r_base, ar, 0.0, TAU, 32, Color(0.30, 0.72, 1.0, 0.74 if _aim_finger != -1 else 0.54), 2.5)
		_stick_canvas.draw_circle(r_base + _aim_vec * ar * 0.70, r_knob, Color(0.45, 0.85, 1.0, 0.76 if _aim_finger != -1 else 0.44))
		if _aim_finger == -1 and font:
			var a_pos := Vector2(r_base.x - ar, r_base.y + float(lbl_sz) * 0.35)
			_stick_canvas.draw_string(font, a_pos + Vector2(1, 1), "AIM", HORIZONTAL_ALIGNMENT_CENTER, ar * 2.0, lbl_sz, Color(0.04, 0.04, 0.07, 0.75))
			_stick_canvas.draw_string(font, a_pos, "AIM", HORIZONTAL_ALIGNMENT_CENTER, ar * 2.0, lbl_sz, Color(0.76, 0.94, 1.0, 0.88))


func _draw_charge_ring() -> void:
	if charge_ratio <= 0.01:
		return
	var c := _charge_ring.size * 0.5
	var r := _charge_ring.size.x * 0.46
	var col := Color(1.0, 0.85, 0.28, 0.95) if charge_ratio >= 1.0 else Color(0.95, 0.58, 0.22, 0.88)
	_charge_ring.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * charge_ratio, 32, col, 5.0)


func _draw_skill_cd_overlay(overlay: Control, slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= skill_cooldown_ratios.size():
		return
	var ratio := clampf(skill_cooldown_ratios[slot_idx], 0.0, 1.0)
	if ratio <= 0.005:
		return
	var c := overlay.size * 0.5
	var r := minf(overlay.size.x, overlay.size.y) * 0.48
	var pts := PackedVector2Array([c])
	var steps := maxi(6, int(round(28.0 * ratio)))
	for i in range(steps + 1):
		var a := -PI * 0.5 + TAU * ratio * (float(i) / float(steps))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	overlay.draw_colored_polygon(pts, Color(0.03, 0.03, 0.06, 0.65))
	overlay.draw_arc(c, r - 1.5, -PI * 0.5, -PI * 0.5 + TAU * ratio, steps, Color(0.95, 0.78, 0.30, 0.85), 2.5)
