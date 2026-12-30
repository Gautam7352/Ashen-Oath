class_name WorldMapModal
extends Control

## Full 11-Zone Node-Based World Map across all 3 Acts / 5 Chapters of Ashen-Oath!

signal zone_selected(zone_id: String)
signal reset_requested()
signal retire_requested()

const NODES: Array[Dictionary] = [
	{"id": "sanctuary", "label": "Ashen Village\n(Hub)", "lv": "Safe", "pos": Vector2(82, 168), "act": 1, "icon": "⌂"},
	{"id": "courtyard", "label": "Old Graveyard\nCh.1 • Lv.1-3", "lv": "1-3", "pos": Vector2(256, 48), "act": 1, "icon": "†"},
	{"id": "nave", "label": "Abandoned Crypt\nCh.1 • Lv.2-4", "lv": "2-4", "pos": Vector2(436, 48), "act": 1, "icon": "◈"},
	{"id": "sanctum", "label": "Warden Sanctum\nCh.1 Boss • Lv.4", "lv": "4", "pos": Vector2(616, 48), "act": 1, "icon": "☠"},
	{"id": "swamp", "label": "Sunken Mire\nCh.2 • Lv.4-6", "lv": "4-6", "pos": Vector2(256, 128), "act": 1, "icon": "≈"},
	{"id": "abbey", "label": "Ruined Cloister\nCh.2 • Lv.5-7", "lv": "5-7", "pos": Vector2(436, 128), "act": 1, "icon": "✦"},
	{"id": "bell_tower", "label": "Brood Tower\nCh.2 Boss • Lv.7", "lv": "7", "pos": Vector2(616, 128), "act": 1, "icon": "☠"},
	{"id": "cove", "label": "Sunken Cove\nCh.3 • Lv.7-9", "lv": "7-9", "pos": Vector2(256, 208), "act": 2, "icon": "⚓"},
	{"id": "lab", "label": "Vaelor's Lab\nCh.4 • Lv.9-11", "lv": "9-11", "pos": Vector2(436, 208), "act": 2, "icon": "⚗"},
	{"id": "wastes", "label": "Shattered Wastes\nCh.5 • Lv.11+", "lv": "11+", "pos": Vector2(256, 288), "act": 3, "icon": "🔥"},
	{"id": "choir_core", "label": "Choir Core\nFinal Boss • Lv.12", "lv": "12", "pos": Vector2(436, 288), "act": 3, "icon": "★"},
]

const EDGES: Array = [
	[0, 1], [1, 2], [2, 3],
	[0, 4], [4, 5], [5, 6],
	[0, 7], [7, 8],
	[8, 9], [9, 10],
]

const RETIRE_CONFIRM_SECONDS: float = 4.0
const RETIRE_DEFAULT_TEXT: String = "Retire Hero -> Legacy Heirloom (NG+)"

var current_zone: String = "sanctuary"
var _unlocked_ids: Array[String] = []
var _retire_armed: bool = false
var _retire_timer: float = 0.0
var _retire_last_sec: int = -1
var _retire_btn: Button = null
var _retire_warn_sb: StyleBoxFlat = null
var _retire_warn_hover_sb: StyleBoxFlat = null


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if not _retire_armed:
		set_process(false)
		return
	_retire_timer -= delta
	if _retire_timer <= 0.0:
		_disarm_retire()
		return
	var sec := int(ceil(_retire_timer))
	if sec != _retire_last_sec and _retire_btn != null and is_instance_valid(_retire_btn):
		_retire_last_sec = sec
		_retire_btn.text = "Tap Again to Retire (%ds)" % sec


func _arm_retire() -> void:
	_retire_armed = true
	_retire_timer = RETIRE_CONFIRM_SECONDS
	_retire_last_sec = int(ceil(_retire_timer))
	if _retire_btn != null and is_instance_valid(_retire_btn):
		_retire_btn.text = "Tap Again to Retire (%ds)" % _retire_last_sec
		_retire_btn.add_theme_stylebox_override("normal", _retire_warn_sb)
		_retire_btn.add_theme_stylebox_override("hover", _retire_warn_hover_sb)
		_retire_btn.add_theme_stylebox_override("pressed", _retire_warn_sb)
		_retire_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	set_process(true)


func _disarm_retire() -> void:
	_retire_armed = false
	_retire_timer = 0.0
	_retire_last_sec = -1
	if _retire_btn != null and is_instance_valid(_retire_btn):
		_retire_btn.text = RETIRE_DEFAULT_TEXT
		_retire_btn.remove_theme_stylebox_override("normal")
		_retire_btn.remove_theme_stylebox_override("hover")
		_retire_btn.remove_theme_stylebox_override("pressed")
		_retire_btn.remove_theme_color_override("font_color")
	set_process(false)


func _on_retire_pressed() -> void:
	if not _retire_armed:
		_arm_retire()
		return
	_disarm_retire()
	retire_requested.emit()


func build(cur_zone: String, secret_counts: Dictionary, zone_meta: Dictionary, visited_zones: Array = [], defeated_boss_zones: Array = []) -> void:
	current_zone = cur_zone
	_unlocked_ids.clear()
	_retire_armed = false
	_retire_timer = 0.0
	_retire_last_sec = -1
	_retire_btn = null
	set_process(false)
	custom_minimum_size = Vector2(716, 396)
	for c in get_children():
		c.queue_free()

	for n in NODES:
		var zid: String = String(n["id"])
		var unlocked := visited_zones.is_empty() or visited_zones.has(zid) or zid == current_zone
		if unlocked:
			_unlocked_ids.append(zid)
		var btn := Button.new()
		var meta: Dictionary = zone_meta.get(zid, {})
		var tot: int = int(meta.get("secrets_total", 0))
		var found: int = int(secret_counts.get(zid, 0))
		var sc: String = ("\n★ %d/%d" % [mini(found, tot), tot]) if tot > 0 else ""
		var boss_tag: String = " ✓" if defeated_boss_zones.has(zid) else ""
		var lock_tag: String = "" if unlocked else " 🔒"
		btn.text = "%s %s%s%s%s" % [n["icon"], n["label"], boss_tag, lock_tag, sc]
		btn.add_theme_font_size_override("font_size", 12)
		btn.position = n["pos"] - Vector2(78, 30)
		btn.custom_minimum_size = Vector2(158, 60)
		btn.size = Vector2(158, 60)
		btn.disabled = not unlocked
		var is_cur := (zid == current_zone)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.16, 0.18, 0.95) if is_cur else (Color(0.10, 0.11, 0.18, 0.94) if unlocked else Color(0.06, 0.06, 0.09, 0.78))
		var border := Color(1.0, 0.84, 0.30) if is_cur else (Color(0.32, 0.32, 0.38) if not unlocked else (Color(0.86, 0.34, 1.0) if n["act"] == 3 else (Color(0.32, 0.85, 1.0) if n["act"] == 2 else Color(0.68, 0.58, 0.36))))
		sb.border_color = border
		sb.set_border_width_all(3 if is_cur else 2)
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("disabled", sb)
		var sb_hover := sb.duplicate() as StyleBoxFlat
		sb_hover.bg_color = sb.bg_color.lightened(0.12)
		btn.add_theme_stylebox_override("hover", sb_hover)
		btn.pressed.connect(func() -> void:
			_disarm_retire()
			zone_selected.emit(zid)
		)
		add_child(btn)

	_retire_warn_sb = StyleBoxFlat.new()
	_retire_warn_sb.bg_color = Color(0.62, 0.14, 0.12, 0.98)
	_retire_warn_sb.border_color = Color(1.0, 0.72, 0.24, 1.0)
	_retire_warn_sb.set_border_width_all(2)
	_retire_warn_sb.set_corner_radius_all(6)
	_retire_warn_sb.content_margin_left = 10
	_retire_warn_sb.content_margin_right = 10
	_retire_warn_sb.content_margin_top = 8
	_retire_warn_sb.content_margin_bottom = 8
	_retire_warn_hover_sb = _retire_warn_sb.duplicate() as StyleBoxFlat
	_retire_warn_hover_sb.bg_color = _retire_warn_sb.bg_color.lightened(0.12)

	var rst := Button.new()
	rst.text = "Oathbound Reset (Respawn All)"
	rst.position = Vector2(72, 334)
	rst.custom_minimum_size = Vector2(266, 46)
	rst.size = Vector2(266, 46)
	rst.pressed.connect(func() -> void:
		_disarm_retire()
		reset_requested.emit()
	)
	add_child(rst)

	var ret := Button.new()
	ret.text = RETIRE_DEFAULT_TEXT
	ret.position = Vector2(360, 334)
	ret.custom_minimum_size = Vector2(292, 46)
	ret.size = Vector2(292, 46)
	ret.pressed.connect(_on_retire_pressed)
	add_child(ret)
	_retire_btn = ret
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.09, 0.88), true)
	for e in EDGES:
		var a_id: String = String(NODES[e[0]]["id"])
		var b_id: String = String(NODES[e[1]]["id"])
		var a: Vector2 = NODES[e[0]]["pos"]
		var b: Vector2 = NODES[e[1]]["pos"]
		var both_open := _unlocked_ids.has(a_id) and _unlocked_ids.has(b_id)
		var edge_col := Color(0.86, 0.70, 0.32, 0.75) if both_open else Color(0.32, 0.34, 0.42, 0.38)
		draw_line(a, b, edge_col, 3.0 if both_open else 2.0)
