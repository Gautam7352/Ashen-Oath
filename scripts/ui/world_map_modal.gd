class_name WorldMapModal
extends Control

## Full 11-Zone Node-Based World Map across all 3 Acts / 5 Chapters of Ashen-Oath!

signal zone_selected(zone_id: String)
signal reset_requested()
signal retire_requested()

const NODES: Array[Dictionary] = [
	{"id": "sanctuary", "label": "Ashen Village\n(Hub)", "pos": Vector2(72, 165), "act": 1, "icon": "⌂"},
	{"id": "courtyard", "label": "Old Graveyard\n(Ch.1)", "pos": Vector2(236, 48), "act": 1, "icon": "†"},
	{"id": "nave", "label": "Abandoned Crypt\n(Ch.1)", "pos": Vector2(406, 48), "act": 1, "icon": "◈"},
	{"id": "sanctum", "label": "Warden Sanctum\n(Ch.1 Boss)", "pos": Vector2(576, 48), "act": 1, "icon": "☠"},
	{"id": "swamp", "label": "Sunken Mire\n(Ch.2)", "pos": Vector2(236, 126), "act": 1, "icon": "≈"},
	{"id": "abbey", "label": "Ruined Cloister\n(Ch.2)", "pos": Vector2(406, 126), "act": 1, "icon": "✦"},
	{"id": "bell_tower", "label": "Brood Tower\n(Ch.2 Boss)", "pos": Vector2(576, 126), "act": 1, "icon": "☠"},
	{"id": "cove", "label": "Sunken Cove\n(Ch.3 Boss)", "pos": Vector2(236, 204), "act": 2, "icon": "⚓"},
	{"id": "lab", "label": "Vaelor's Lab\n(Ch.4 Boss)", "pos": Vector2(406, 204), "act": 2, "icon": "⚗"},
	{"id": "wastes", "label": "Shattered Wastes\n(Ch.5)", "pos": Vector2(236, 282), "act": 3, "icon": "🔥"},
	{"id": "choir_core", "label": "Choir Core\n(Final Boss)", "pos": Vector2(406, 282), "act": 3, "icon": "★"},
]

const EDGES: Array = [
	[0, 1], [1, 2], [2, 3],
	[0, 4], [4, 5], [5, 6],
	[0, 7], [7, 8],
	[8, 9], [9, 10],
]

var current_zone: String = "sanctuary"


func build(cur_zone: String, secret_counts: Dictionary, zone_meta: Dictionary) -> void:
	current_zone = cur_zone
	custom_minimum_size = Vector2(675, 385)
	for c in get_children():
		c.queue_free()

	for n in NODES:
		var zid: String = n["id"]
		var btn := Button.new()
		var meta: Dictionary = zone_meta.get(zid, {})
		var tot: int = int(meta.get("secrets_total", 0))
		var sc: String = ("\n★ %d/%d" % [int(secret_counts.get(zid, 0)), tot]) if tot > 0 else ""
		btn.text = "%s %s%s" % [n["icon"], n["label"], sc]
		btn.position = n["pos"] - Vector2(68, 28)
		btn.custom_minimum_size = Vector2(138, 56)
		var is_cur := (zid == current_zone)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.55, 0.16, 0.18, 0.95) if is_cur else Color(0.10, 0.11, 0.18, 0.94)
		var border := Color(1.0, 0.84, 0.30) if is_cur else (Color(0.86, 0.34, 1.0) if n["act"] == 3 else (Color(0.32, 0.85, 1.0) if n["act"] == 2 else Color(0.68, 0.58, 0.36)))
		sb.border_color = border
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", sb)
		btn.pressed.connect(func() -> void: zone_selected.emit(zid))
		add_child(btn)

	var rst := Button.new()
	rst.text = "Oathbound Reset (Respawn All)"
	rst.position = Vector2(70, 336)
	rst.custom_minimum_size = Vector2(250, 34)
	rst.pressed.connect(func() -> void: reset_requested.emit())
	add_child(rst)

	var ret := Button.new()
	ret.text = "Retire Hero -> Legacy Heirloom (NG+)"
	ret.position = Vector2(345, 336)
	ret.custom_minimum_size = Vector2(265, 34)
	ret.pressed.connect(func() -> void: retire_requested.emit())
	add_child(ret)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.09, 0.88), true)
	for e in EDGES:
		var a: Vector2 = NODES[e[0]]["pos"]
		var b: Vector2 = NODES[e[1]]["pos"]
		draw_line(a, b, Color(0.76, 0.62, 0.30, 0.55), 3.0)
