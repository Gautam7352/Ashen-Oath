class_name TextureFactory
extends RefCounted

## Generates crisp seamless stylized PBR textures (albedo + bump/normal feeling)
## procedurally in memory so every floor, stone wall, grass turf, and wood prop
## looks rich and handcrafted with zero external binary asset dependencies.

static var _cache: Dictionary = {}


static func get_material(kind: String, uv_scale: Vector3 = Vector3(1, 1, 1)) -> StandardMaterial3D:
	var key := "%s_%.1f_%.1f" % [kind, uv_scale.x, uv_scale.y]
	if _cache.has(key):
		return _cache[key]

	var mat := StandardMaterial3D.new()
	mat.uv1_scale = uv_scale
	mat.uv1_triplanar = false

	match kind:
		"cobble":
			mat.albedo_texture = _make_cobble_tex(Color(0.24, 0.23, 0.27), Color(0.11, 0.10, 0.13), 128, 7)
			mat.roughness = 0.88
		"graveyard_grass":
			mat.albedo_texture = _make_moss_turf_tex(Color(0.14, 0.21, 0.16), Color(0.09, 0.13, 0.11), 128, 19)
			mat.roughness = 0.96
		"crypt_stone":
			mat.albedo_texture = _make_tile_tex(Color(0.19, 0.18, 0.25), Color(0.08, 0.07, 0.11), 128, 4, 31)
			mat.roughness = 0.78
		"sanctum_stone":
			mat.albedo_texture = _make_tile_tex(Color(0.24, 0.14, 0.17), Color(0.10, 0.05, 0.07), 128, 4, 47)
			mat.roughness = 0.72
		"wall_stone":
			mat.albedo_texture = _make_brick_tex(Color(0.25, 0.24, 0.29), Color(0.09, 0.08, 0.12), 128, 61)
			mat.roughness = 0.90
		"wood":
			mat.albedo_texture = _make_wood_tex(Color(0.36, 0.22, 0.13), Color(0.22, 0.12, 0.07), 64, 73)
			mat.roughness = 0.82
		"iron":
			mat.albedo_color = Color(0.28, 0.30, 0.34)
			mat.metallic = 0.75
			mat.roughness = 0.42
		"steel":
			mat.albedo_color = Color(0.76, 0.79, 0.84)
			mat.metallic = 0.88
			mat.roughness = 0.26
		"gold":
			mat.albedo_color = Color(0.92, 0.74, 0.28)
			mat.metallic = 0.85
			mat.roughness = 0.28
		"leather":
			mat.albedo_color = Color(0.20, 0.14, 0.11)
			mat.roughness = 0.82
		"bone":
			mat.albedo_color = Color(0.84, 0.80, 0.70)
			mat.roughness = 0.65
		_:
			mat.albedo_color = Color(0.35, 0.35, 0.4)

	_cache[key] = mat
	return mat


static func _make_cobble_tex(base_col: Color, mortar_col: Color, size: int, seed_val: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var rows := 6
	var row_h := float(size) / float(rows)
	var stone_shades: Array[float] = []
	for i in range(rows * 6):
		stone_shades.append(rng.randf_range(0.78, 1.24))

	for y in range(size):
		var row := int(float(y) / row_h)
		var local_y := fmod(float(y), row_h)
		var offset := (row % 2) * (size / 8.0)
		var cols := 4
		var col_w := float(size) / float(cols)
		for x in range(size):
			var fx := fmod(float(x) + offset, float(size))
			var col := int(fx / col_w)
			var local_x := fmod(fx, col_w)
			var edge_x := minf(local_x, col_w - local_x)
			var edge_y := minf(local_y, row_h - local_y)
			var is_mortar := edge_x < 2.0 or edge_y < 2.0 or (edge_x + edge_y < 4.5)
			if is_mortar:
				img.set_pixel(x, y, mortar_col)
			else:
				var shade := stone_shades[(row * 6 + col) % stone_shades.size()]
				var grit := rng.randf_range(0.92, 1.06)
				var c := Color(base_col.r * shade * grit, base_col.g * shade * grit, base_col.b * shade * grit, 1.0)
				if edge_y < 4.0 and local_y < row_h * 0.5:
					c = c.lightened(0.08)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _make_moss_turf_tex(base_col: Color, dark_col: Color, size: int, seed_val: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in range(size):
		for x in range(size):
			var wave := 0.5 + 0.5 * sin(float(x) * 0.14) * cos(float(y) * 0.12)
			var wave2 := 0.5 + 0.5 * sin(float(x + y) * 0.22)
			var mix_v := clampf(wave * 0.55 + wave2 * 0.25 + rng.randf_range(-0.12, 0.14), 0.0, 1.0)
			var c := dark_col.lerp(base_col, mix_v)
			if rng.randf() < 0.015:
				c = c.lightened(0.22) # Subtle clover / whimsical moss fleck
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _make_tile_tex(base_col: Color, grout_col: Color, size: int, grid: int, seed_val: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var cell := float(size) / float(grid)
	var shades: Array[float] = []
	for i in range(grid * grid):
		shades.append(rng.randf_range(0.84, 1.18))
	for y in range(size):
		var gy := int(float(y) / cell)
		var ly := fmod(float(y), cell)
		for x in range(size):
			var gx := int(float(x) / cell)
			var lx := fmod(float(x), cell)
			if lx < 1.8 or ly < 1.8 or (cell - lx) < 1.4 or (cell - ly) < 1.4:
				img.set_pixel(x, y, grout_col)
			else:
				var s := shades[gy * grid + gx] * rng.randf_range(0.94, 1.05)
				var c := Color(base_col.r * s, base_col.g * s, base_col.b * s, 1.0)
				if lx < 4.0 or ly < 4.0:
					c = c.lightened(0.10)
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _make_brick_tex(base_col: Color, mortar_col: Color, size: int, seed_val: int) -> ImageTexture:
	return _make_cobble_tex(base_col, mortar_col, size, seed_val)


static func _make_wood_tex(base_col: Color, grain_col: Color, size: int, seed_val: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for y in range(size):
		var plank_edge := (y % 16) == 0
		for x in range(size):
			if plank_edge:
				img.set_pixel(x, y, grain_col.darkened(0.35))
			else:
				var grain := 0.5 + 0.5 * sin(float(y) * 0.9 + sin(float(x) * 0.12) * 1.6)
				var c := grain_col.lerp(base_col, grain * rng.randf_range(0.85, 1.08))
				img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
