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

var current_zone: String = "sanctuary"
var _unlocked_ids: Array[String] = []


func build(cur_zone: String, secret_counts: Dictionary, zone_meta: Dictionary, visited_zones: Array = [], defeated_boss_zones: Array = []) -> void:
	current_zone = cur_zone
	_unlocked_ids.clear()
	custom_minimum_size = Vector2(716, 392)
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
		btn.add_theme_font_size_override("font_size", 11)
		btn.position = n["pos"] - Vector2(78, 30)
		btn.custom_minimum_size = Vector2(158, 60)
		btn.disabled = not unlocked
		var is_cur := (zid == current_zone)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.16, 0.18, 0.95) if is_cur else (Color(0.10, 0.11, 0.18, 0.94) if unlocked else Color(0.06, 0.06, 0.09, 0.78))
		var border := Color(1.0, 0.84, 0.30) if is_cur else (Color(0.32, 0.32, 0.38) if not unlocked else (Color(0.86, 0.34, 1.0) if n["act"] == 3 else (Color(0.32, 0.85, 1.0) if n["act"] == 2 else Color(0.68, 0.58, 0.36))))
		sb.border_color = border
		sb.set_border_width_all(3 if is_cur else 2)
		sb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("disabled", sb)
		var sb_hover := sb.duplicate() as StyleBoxFlat
		sb_hover.bg_color = sb.bg_color.lightened(0.12)
		btn.add_theme_stylebox_override("hover", sb_hover)
		btn.pressed.connect(func() -> void: zone_selected.emit(zid))
		add_child(btn)

	var rst := Button.new()
	rst.text = "Oathbound Reset (Respawn All)"
	rst.position = Vector2(80, 342)
	rst.custom_minimum_size = Vector2(260, 34)
	rst.pressed.connect(func() -> void: reset_requested.emit())
	add_child(rst)

	var ret := Button.new()
	ret.text = "Retire Hero -> Legacy Heirloom (NG+)"
	ret.position = Vector2(366, 342)
	ret.custom_minimum_size = Vector2(275, 34)
	ret.pressed.connect(func() -> void: retire_requested.emit())
	add_child(ret)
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
