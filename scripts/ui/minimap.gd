class_name MinimapUI
extends Control

## Live stylized dark-fantasy minimap showing zone bounds, player arrow,
## enemies (red/violet/boss), secrets (gold stars), and portals (cyan rings).

var zone_center: Vector3 = Vector3.ZERO
var zone_half_size: Vector2 = Vector2(14, 14)
var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var enemy_dots: Array[Dictionary] = []
var secret_dots: Array[Vector3] = []
var portal_dots: Array[Vector3] = []
var companion_pos: Vector3 = Vector3.ZERO
var show_companion: bool = false


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.06, 0.06, 0.10, 0.85), true)
	draw_rect(rect, Color(0.76, 0.60, 0.26, 0.90), false, 2.0)

	# Crosshair grid lines
	var c := size * 0.5
	draw_line(Vector2(c.x, 4), Vector2(c.x, size.y - 4), Color(1, 1, 1, 0.08), 1.0)
	draw_line(Vector2(4, c.y), Vector2(size.x - 4, c.y), Color(1, 1, 1, 0.08), 1.0)

	for p in portal_dots:
		draw_circle(_to_map(p), 4.0, Color(0.32, 0.82, 1.0))

	for s in secret_dots:
		draw_circle(_to_map(s), 4.5, Color(1.0, 0.85, 0.25))

	for ed in enemy_dots:
		var col := Color(0.95, 0.24, 0.26)
		var r := 3.0
		if bool(ed.get("boss", false)):
			col = Color(1.0, 0.15, 0.35)
			r = 6.0
		elif bool(ed.get("spectral", false)):
			col = Color(0.68, 0.36, 1.0)
		draw_circle(_to_map(ed["pos"]), r, col)

	if show_companion:
		draw_circle(_to_map(companion_pos), 3.6, Color(0.28, 0.95, 0.56))

	# Player chevron
	var pp := _to_map(player_pos)
	draw_circle(pp, 4.5, Color(0.98, 0.88, 0.45))
	var fwd := Vector2(sin(player_yaw), cos(player_yaw)) * 7.5
	draw_line(pp, pp + fwd, Color(1, 1, 1), 2.0)


func _to_map(wp: Vector3) -> Vector2:
	var dx := clampf((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x), -0.92, 0.92)
	var dz := clampf((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y), -0.92, 0.92)
	return size * 0.5 + Vector2(dx * size.x * 0.45, dz * size.y * 0.45)
