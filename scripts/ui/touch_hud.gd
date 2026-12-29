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

var _atk_btn: Button
var _roll_btn: Button
var _swap_btn: Button
var _potion_btn: Button
var _hand_btn: Button
var _skill_btns: Array[Button] = []
var _atk_held: bool = false
var _charge_ring: Control
var _stick_canvas: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	set_control_mode(control_mode)


func set_control_mode(m: String) -> void:
	control_mode = m if m in ["arcade", "dual_stick"] else "arcade"
	if _atk_btn:
		_atk_btn.visible = (control_mode == "arcade")
	if _charge_ring:
		_charge_ring.visible = (control_mode == "arcade")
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
	pivot_offset = size * 0.5
	scale = Vector2(1.0, 1.0) * clampf(scale_val, 0.75, 1.35)


func _build_ui() -> void:
	_stick_canvas = Control.new()
	_stick_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stick_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_canvas.draw.connect(_draw_sticks)
	add_child(_stick_canvas)

	_atk_btn = _make_circle_btn("ATK", Vector2(-132, -138), Vector2(96, 96), Color(0.68, 0.18, 0.22, 0.92), Color(0.95, 0.76, 0.30))
	_atk_btn.button_down.connect(func() -> void:
		_atk_held = true
		attack_pressed.emit()
	)
	_atk_btn.button_up.connect(func() -> void:
		if _atk_held:
			_atk_held = false
			attack_released.emit()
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

	_roll_btn = _make_circle_btn("ROLL", Vector2(-236, -110), Vector2(72, 72), Color(0.14, 0.20, 0.34, 0.92), Color(0.76, 0.84, 0.98))
	_roll_btn.pressed.connect(func() -> void: dodge_pressed.emit())
	add_child(_roll_btn)

	_hand_btn = _make_circle_btn("HAND", Vector2(-218, -206), Vector2(64, 64), Color(0.12, 0.22, 0.18, 0.90), Color(0.45, 0.88, 0.62))
	_hand_btn.pressed.connect(func() -> void: interact_pressed.emit())
	add_child(_hand_btn)

	_swap_btn = _make_circle_btn("SWAP", Vector2(-128, -238), Vector2(60, 60), Color(0.24, 0.14, 0.34, 0.90), Color(0.76, 0.45, 1.0))
	_swap_btn.pressed.connect(func() -> void: swap_pressed.emit())
	add_child(_swap_btn)

	_potion_btn = _make_circle_btn("POT", Vector2(-320, -104), Vector2(60, 60), Color(0.12, 0.28, 0.16, 0.92), Color(0.35, 0.95, 0.48))
	_potion_btn.pressed.connect(func() -> void: potion_pressed.emit())
	add_child(_potion_btn)

	_skill_btns.clear()
	var offsets := [
		Vector2(-304, -184),
		Vector2(-268, -268),
		Vector2(-190, -296),
		Vector2(-100, -314),
	]
	for i in range(4):
		var sb := _make_circle_btn("S%d" % (i + 1), offsets[i], Vector2(54, 54), Color(0.10, 0.11, 0.19, 0.92), Color(0.78, 0.60, 0.26))
		var idx := i
		sb.pressed.connect(func() -> void: skill_pressed.emit(idx))
		add_child(sb)
		_skill_btns.append(sb)


func _make_circle_btn(lbl: String, pos_off: Vector2, btn_size: Vector2, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = lbl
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
	b.add_theme_stylebox_override("normal", sb)
	var sp := sb.duplicate()
	sp.bg_color = bg.lightened(0.18)
	b.add_theme_stylebox_override("pressed", sp)
	b.add_theme_font_size_override("font_size", 12)
	return b


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var half_w := size.x * 0.5
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < half_w and _move_finger == -1:
				_move_finger = event.index
				_move_origin = event.position
				_move_vec = Vector2.ZERO
			elif control_mode == "dual_stick" and event.position.x >= half_w and _aim_finger == -1:
				if event.position.y > size.y * 0.45 and event.position.x < size.x - 160.0 or event.position.y > size.y * 0.62:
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
		_stick_canvas.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _move_finger:
			var delta: Vector2 = event.position - _move_origin
			_move_vec = (delta / STICK_RADIUS).limit_length(1.0)
			move_vector_changed.emit(_move_vec)
			_stick_canvas.queue_redraw()
		elif event.index == _aim_finger:
			var delta: Vector2 = event.position - _aim_origin
			_aim_vec = (delta / STICK_RADIUS).limit_length(1.0)
			aim_vector_changed.emit(_aim_vec)
			_stick_canvas.queue_redraw()


func _draw_sticks() -> void:
	# Always show a faint anchor ring in bottom-left so mobile players know where to place thumb
	var idle_c := Vector2(124.0, size.y - 124.0)
	var base_c := _move_origin if _move_finger != -1 else idle_c
	_stick_canvas.draw_arc(base_c, STICK_RADIUS, 0.0, TAU, 32, Color(0.78, 0.60, 0.26, 0.55 if _move_finger != -1 else 0.26), 2.5)
	_stick_canvas.draw_circle(base_c + _move_vec * STICK_RADIUS * 0.72, 24.0, Color(0.95, 0.80, 0.36, 0.62 if _move_finger != -1 else 0.25))

	if control_mode == "dual_stick":
		var r_idle := Vector2(size.x - 134.0, size.y - 128.0)
		var r_base := _aim_origin if _aim_finger != -1 else r_idle
		_stick_canvas.draw_arc(r_base, STICK_RADIUS, 0.0, TAU, 32, Color(0.30, 0.72, 1.0, 0.62 if _aim_finger != -1 else 0.30), 2.5)
		_stick_canvas.draw_circle(r_base + _aim_vec * STICK_RADIUS * 0.72, 22.0, Color(0.45, 0.85, 1.0, 0.68 if _aim_finger != -1 else 0.26))


func _draw_charge_ring() -> void:
	if charge_ratio <= 0.01:
		return
	var c := _charge_ring.size * 0.5
	var r := _charge_ring.size.x * 0.46
	var col := Color(1.0, 0.85, 0.28, 0.95) if charge_ratio >= 1.0 else Color(0.95, 0.58, 0.22, 0.88)
	_charge_ring.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * charge_ratio, 32, col, 5.0)
