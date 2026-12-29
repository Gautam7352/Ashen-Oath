class_name MinimapUI
extends Control

## Live Shadowborn-aligned dark-fantasy minimap featuring:
## - Persistent Fog-of-War explored grid cells
## - Subtle room border outlines
## - Portals (cyan), Secrets (amber stars), Enemies (red/violet/boss), Companion (emerald), Player chevron.

const GRID_RES: int = 18

var zone_id: String = "sanctuary"
var zone_center: Vector3 = Vector3.ZERO
var zone_half_size: Vector2 = Vector2(14, 14)
var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
var enemy_dots: Array[Dictionary] = []
var secret_dots: Array[Vector3] = []
var portal_dots: Array[Vector3] = []
var companion_pos: Vector3 = Vector3.ZERO
var show_companion: bool = false
var explored_cells: Array = [] # Array of "x,y" strings from SaveSystem
var fog_enabled: bool = true


func world_to_cell(wp: Vector3) -> Vector2i:
	var nx := clampf(((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x)) * 0.5 + 0.5, 0.0, 0.999)
	var nz := clampf(((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y)) * 0.5 + 0.5, 0.0, 0.999)
	return Vector2i(int(nx * GRID_RES), int(nz * GRID_RES))


func reveal_around_player(save_sys: RefCounted, radius_cells: int = 2) -> bool:
	var c := world_to_cell(player_pos)
	var changed := false
	for dy in range(-radius_cells, radius_cells + 1):
		for dx in range(-radius_cells, radius_cells + 1):
			var cx := clampi(c.x + dx, 0, GRID_RES - 1)
			var cy := clampi(c.y + dy, 0, GRID_RES - 1)
			if save_sys and save_sys.mark_cell_explored(zone_id, cx, cy):
				changed = true
	if save_sys:
		explored_cells = save_sys.get_explored_cells(zone_id)
	return changed


func _is_cell_revealed(cx: int, cy: int) -> bool:
	if not fog_enabled:
		return true
	return explored_cells.has("%d,%d" % [cx, cy])


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.03, 0.03, 0.06, 0.92), true)

	var cell_w := size.x / float(GRID_RES)
	var cell_h := size.y / float(GRID_RES)

	# Revealed floor tiles (subtle room readability vs unexplored fog)
	for gy in range(GRID_RES):
		for gx in range(GRID_RES):
			if _is_cell_revealed(gx, gy):
				var r := Rect2(Vector2(gx * cell_w, gy * cell_h), Vector2(cell_w + 0.5, cell_h + 0.5))
				draw_rect(r, Color(0.11, 0.12, 0.20, 0.90), true)

	# Subtle zone boundary outline
	draw_rect(rect.grow(-2.0), Color(0.32, 0.34, 0.48, 0.45), false, 1.0)
	draw_rect(rect, Color(0.78, 0.60, 0.26, 0.92), false, 2.0)

	for p in portal_dots:
		draw_circle(_to_map(p), 3.8, Color(0.32, 0.85, 1.0))

	for s in secret_dots:
		var sc := world_to_cell(s)
		if _is_cell_revealed(sc.x, sc.y) or zone_id == "sanctuary":
			draw_circle(_to_map(s), 4.2, Color(0.95, 0.72, 0.29))

	for ed in enemy_dots:
		var ec := world_to_cell(ed["pos"])
		if not _is_cell_revealed(ec.x, ec.y) and not bool(ed.get("boss", false)):
			continue
		var col := Color(0.95, 0.24, 0.26)
		var r := 2.8
		if bool(ed.get("boss", false)):
			col = Color(1.0, 0.18, 0.36)
			r = 5.5
		elif bool(ed.get("spectral", false)):
			col = Color(0.70, 0.38, 1.0)
		draw_circle(_to_map(ed["pos"]), r, col)

	if show_companion:
		draw_circle(_to_map(companion_pos), 3.4, Color(0.27, 0.83, 0.51))

	# Player chevron
	var pp := _to_map(player_pos)
	draw_circle(pp, 4.2, Color(0.98, 0.88, 0.45))
	var fwd := Vector2(sin(player_yaw), cos(player_yaw)) * 7.2
	draw_line(pp, pp + fwd, Color(1, 1, 1), 2.0)


func _to_map(wp: Vector3) -> Vector2:
	var dx := clampf((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x), -0.92, 0.92)
	var dz := clampf((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y), -0.92, 0.92)
	return size * 0.5 + Vector2(dx * size.x * 0.45, dz * size.y * 0.45)
