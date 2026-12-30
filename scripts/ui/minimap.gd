class_name MinimapUI
extends Control

## Live Shadowborn-aligned dark-fantasy minimap featuring:
## - Persistent Fog-of-War explored grid (supports both 16x16 bitmask & cell list)
## - Proximity-revealed secret shimmers (12m pulsing gold glow)
## - Portals (cyan), Enemies (red/violet/boss), Companion (emerald), Player chevron.

const FOG_GRID: int = 16
const GRID_RES: int = 18
const SECRET_SHIMMER_DIST: float = 12.0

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
var explored_rows: Array[int] = []
var explored_cells: Array = [] # Array of "x,y" strings from SaveSystem
var fog_enabled: bool = true
var pulse_time: float = 0.0
var reveal_all_secrets: bool = false


func _ready() -> void:
	_ensure_grid()


func _ensure_grid() -> void:
	if explored_rows.size() != FOG_GRID:
		explored_rows.clear()
		for _r in range(FOG_GRID):
			explored_rows.append(0)


func load_grid(rows: Array) -> void:
	explored_rows.clear()
	for r in range(FOG_GRID):
		explored_rows.append(int(rows[r]) if r < rows.size() else 0)


func export_grid() -> Array[int]:
	_ensure_grid()
	return explored_rows.duplicate()


func mark_explored(world_pos: Vector3, reveal_radius_cells: float = 2.2) -> bool:
	_ensure_grid()
	var cell := _world_to_fog_cell(world_pos)
	var changed := false
	var r_ceil := int(ceil(reveal_radius_cells))
	var r_sq := reveal_radius_cells * reveal_radius_cells
	for dz in range(-r_ceil, r_ceil + 1):
		var gz := cell.y + dz
		if gz < 0 or gz >= FOG_GRID:
			continue
		for dx in range(-r_ceil, r_ceil + 1):
			var gx := cell.x + dx
			if gx < 0 or gx >= FOG_GRID:
				continue
			if float(dx * dx + dz * dz) <= r_sq:
				var bit := 1 << gx
				if (explored_rows[gz] & bit) == 0:
					explored_rows[gz] |= bit
					changed = true
	return changed


func is_pos_explored(world_pos: Vector3) -> bool:
	if not fog_enabled:
		return true
	_ensure_grid()
	var fc := _world_to_fog_cell(world_pos)
	if (explored_rows[fc.y] & (1 << fc.x)) != 0:
		return true
	if not explored_cells.is_empty():
		var cc := world_to_cell(world_pos)
		return explored_cells.has("%d,%d" % [cc.x, cc.y])
	return false


func world_to_cell(wp: Vector3) -> Vector2i:
	var nx := clampf(((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x)) * 0.5 + 0.5, 0.0, 0.999)
	var nz := clampf(((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y)) * 0.5 + 0.5, 0.0, 0.999)
	return Vector2i(int(nx * float(GRID_RES)), int(nz * float(GRID_RES)))


func _world_to_fog_cell(wp: Vector3) -> Vector2i:
	var nx := clampf(((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x)) * 0.5 + 0.5, 0.0, 0.999)
	var nz := clampf(((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y)) * 0.5 + 0.5, 0.0, 0.999)
	return Vector2i(int(nx * float(FOG_GRID)), int(nz * float(FOG_GRID)))


func reveal_around_player(save_sys: RefCounted, radius_cells: int = 2) -> bool:
	var changed := mark_explored(player_pos, float(radius_cells) + 0.2)
	var c := world_to_cell(player_pos)
	for dy in range(-radius_cells, radius_cells + 1):
		for dx in range(-radius_cells, radius_cells + 1):
			var cx := clampi(c.x + dx, 0, GRID_RES - 1)
			var cy := clampi(c.y + dy, 0, GRID_RES - 1)
			if save_sys and save_sys.has_method("mark_cell_explored") and save_sys.mark_cell_explored(zone_id, cx, cy):
				changed = true
	if save_sys and save_sys.has_method("get_explored_cells"):
		explored_cells = save_sys.get_explored_cells(zone_id)
	return changed


func _is_cell_revealed(cx: int, cy: int) -> bool:
	if not fog_enabled:
		return true
	return explored_cells.has("%d,%d" % [cx, cy])


func _draw() -> void:
	_ensure_grid()
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.03, 0.03, 0.06, 0.92), true)

	var pad := 4.0
	var inner_w := maxf(1.0, size.x - pad * 2.0)
	var inner_h := maxf(1.0, size.y - pad * 2.0)
	if not explored_cells.is_empty():
		var cw18 := size.x / float(GRID_RES)
		var ch18 := size.y / float(GRID_RES)
		for gy in range(GRID_RES):
			for gx in range(GRID_RES):
				if _is_cell_revealed(gx, gy):
					draw_rect(Rect2(Vector2(gx * cw18, gy * ch18), Vector2(cw18 + 0.5, ch18 + 0.5)), Color(0.16, 0.17, 0.27, 0.92), true)
	else:
		var cw := inner_w / float(FOG_GRID)
		var ch := inner_h / float(FOG_GRID)
		for gz in range(FOG_GRID):
			var row_mask := explored_rows[gz]
			if row_mask == 0:
				continue
			for gx in range(FOG_GRID):
				if (row_mask & (1 << gx)) != 0:
					draw_rect(Rect2(pad + float(gx) * cw, pad + float(gz) * ch, cw + 0.6, ch + 0.6), Color(0.18, 0.17, 0.26, 0.94), true)

	var c := size * 0.5
	draw_line(Vector2(c.x, 4), Vector2(c.x, size.y - 4), Color(1, 1, 1, 0.07), 1.0)
	draw_line(Vector2(4, c.y), Vector2(size.x - 4, c.y), Color(1, 1, 1, 0.07), 1.0)
	draw_rect(rect.grow(-2.0), Color(0.32, 0.34, 0.48, 0.45), false, 1.0)
	draw_rect(rect, Color(0.84, 0.66, 0.30, 0.96), false, 2.0)

	for p in portal_dots:
		if is_pos_explored(p) or player_pos.distance_to(p) <= 18.0:
			draw_circle(_to_map(p), 3.8, Color(0.32, 0.85, 1.0))

	var shimmer := 0.55 + 0.45 * sin(pulse_time * 5.2)
	for s in secret_dots:
		var dist := player_pos.distance_to(s)
		if reveal_all_secrets or is_pos_explored(s) or dist <= SECRET_SHIMMER_DIST or zone_id == "sanctuary":
			var sp := _to_map(s)
			var alpha := 0.95 if dist <= SECRET_SHIMMER_DIST else 0.65
			draw_circle(sp, 4.8 + shimmer * 1.4, Color(1.0, 0.85, 0.25, 0.26 * alpha))
			draw_circle(sp, 3.6, Color(0.98, 0.82, 0.29, alpha * (0.72 + 0.28 * shimmer)))

	for ed in enemy_dots:
		var epos: Vector3 = ed["pos"]
		var is_boss := bool(ed.get("boss", false))
		if not is_boss and not is_pos_explored(epos) and player_pos.distance_to(epos) > 15.0:
			continue
		var col := Color(0.95, 0.24, 0.26)
		var r := 3.0
		var ep := _to_map(epos)
		if is_boss:
			col = Color(1.0, 0.16, 0.36, 0.82 + 0.18 * shimmer)
			r = 5.6
			draw_circle(ep, r + 1.1, Color(0.05, 0.02, 0.04, 0.88))
		elif bool(ed.get("spectral", false)):
			col = Color(0.68, 0.36, 1.0)
		draw_circle(ep, r, col)

	if show_companion:
		draw_circle(_to_map(companion_pos), 3.4, Color(0.27, 0.83, 0.51))

	var pp := _to_map(player_pos)
	draw_circle(pp, 5.2, Color(0.02, 0.02, 0.04, 0.90))
	draw_circle(pp, 4.2, Color(0.98, 0.88, 0.45))
	var fwd := Vector2(sin(player_yaw), cos(player_yaw)) * 8.0
	draw_line(pp, pp + fwd, Color(1, 1, 1), 2.2)


func _to_map(wp: Vector3) -> Vector2:
	var dx := clampf((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x), -0.92, 0.92)
	var dz := clampf((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y), -0.92, 0.92)
	return size * 0.5 + Vector2(dx * size.x * 0.45, dz * size.y * 0.45)
