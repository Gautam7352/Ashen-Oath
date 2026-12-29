class_name MinimapUI
extends Control

## Live stylized dark-fantasy minimap with 16x16 fog-of-war explored grid,
## proximity-revealed secret shimmers (12m), enemies, companion, and portals.

const FOG_GRID: int = 16
const SECRET_SHIMMER_DIST: float = 12.0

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
	var cell := _world_to_cell(world_pos)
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
	_ensure_grid()
	var cell := _world_to_cell(world_pos)
	return (explored_rows[cell.y] & (1 << cell.x)) != 0


func _world_to_cell(wp: Vector3) -> Vector2i:
	var nx := clampf(((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x)) * 0.5 + 0.5, 0.0, 0.999)
	var nz := clampf(((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y)) * 0.5 + 0.5, 0.0, 0.999)
	return Vector2i(int(nx * float(FOG_GRID)), int(nz * float(FOG_GRID)))


func _draw() -> void:
	_ensure_grid()
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.03, 0.03, 0.06, 0.92), true)

	# Fog-of-war explored floor tiles
	var pad := 4.0
	var inner_w := maxf(1.0, size.x - pad * 2.0)
	var inner_h := maxf(1.0, size.y - pad * 2.0)
	var cw := inner_w / float(FOG_GRID)
	var ch := inner_h / float(FOG_GRID)
	for gz in range(FOG_GRID):
		var row_mask := explored_rows[gz]
		if row_mask == 0:
			continue
		for gx in range(FOG_GRID):
			if (row_mask & (1 << gx)) != 0:
				var cell_rect := Rect2(pad + float(gx) * cw, pad + float(gz) * ch, cw + 0.6, ch + 0.6)
				draw_rect(cell_rect, Color(0.16, 0.15, 0.22, 0.92), true)

	# Crosshair grid lines
	var c := size * 0.5
	draw_line(Vector2(c.x, 4), Vector2(c.x, size.y - 4), Color(1, 1, 1, 0.07), 1.0)
	draw_line(Vector2(4, c.y), Vector2(size.x - 4, c.y), Color(1, 1, 1, 0.07), 1.0)
	draw_rect(rect, Color(0.76, 0.60, 0.26, 0.90), false, 2.0)

	for p in portal_dots:
		if is_pos_explored(p) or player_pos.distance_to(p) <= 18.0:
			draw_circle(_to_map(p), 4.0, Color(0.32, 0.82, 1.0))

	# Unfound secrets: subtle pulsing gold shimmer when within 12m (or hint enabled)
	var shimmer := 0.55 + 0.45 * sin(pulse_time * 5.2)
	for s in secret_dots:
		var dist := player_pos.distance_to(s)
		if reveal_all_secrets or dist <= SECRET_SHIMMER_DIST:
			var sp := _to_map(s)
			var alpha := 0.95 if dist <= SECRET_SHIMMER_DIST else 0.55
			draw_circle(sp, 4.8 + shimmer * 1.4, Color(1.0, 0.85, 0.25, 0.28 * alpha))
			draw_circle(sp, 3.6, Color(1.0, 0.88, 0.30, alpha * (0.72 + 0.28 * shimmer)))

	for ed in enemy_dots:
		var epos: Vector3 = ed["pos"]
		var is_boss := bool(ed.get("boss", false))
		if not is_boss and not is_pos_explored(epos) and player_pos.distance_to(epos) > 15.0:
			continue
		var col := Color(0.95, 0.24, 0.26)
		var r := 3.0
		if is_boss:
			col = Color(1.0, 0.15, 0.35, 0.82 + 0.18 * shimmer)
			r = 5.8
		elif bool(ed.get("spectral", false)):
			col = Color(0.68, 0.36, 1.0)
		draw_circle(_to_map(epos), r, col)

	if show_companion:
		draw_circle(_to_map(companion_pos), 3.6, Color(0.28, 0.95, 0.56))

	# Player chevron
	var pp := _to_map(player_pos)
	draw_circle(pp, 4.2, Color(0.98, 0.88, 0.45))
	var fwd := Vector2(sin(player_yaw), cos(player_yaw)) * 7.5
	draw_line(pp, pp + fwd, Color(1, 1, 1), 2.0)


func _to_map(wp: Vector3) -> Vector2:
	var dx := clampf((wp.x - zone_center.x) / maxf(1.0, zone_half_size.x), -0.92, 0.92)
	var dz := clampf((wp.z - zone_center.z) / maxf(1.0, zone_half_size.y), -0.92, 0.92)
	return size * 0.5 + Vector2(dx * size.x * 0.45, dz * size.y * 0.45)
