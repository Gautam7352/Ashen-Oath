class_name Chapter34Builder
extends RefCounted

## Builds Act II:
##   - Chapter 3: Sunken Cove (72x56 — pirate boardwalk, cannon kegs, Captain Dreadhollow -> Shard #3)
##   - Chapter 4: Vaelor's Clockwork Lab (72x56 — Looking Glass Mirror Puzzle, Lord Malcor Vaelor -> Shard #4!)

const D_PATH := "res://assets/models/kaykit/dungeon/"
const H_PATH := "res://assets/models/kaykit/halloween/"
const TexFactory := preload("res://scripts/visuals/texture_factory.gd")
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const C1 := preload("res://scripts/world/zones/chapter1_builder.gd")
const MirrorScript := preload("res://scripts/world/props/mirror_puzzle.gd")


static func build_all(host: Node3D) -> void:
	host._build_target_zone = "cove"
	_build_cove(host)
	host._build_target_zone = "lab"
	_build_lab(host)


# ==================== CHAPTER 3: SUNKEN COVE (72x56) ====================
static func _build_cove(h: Node3D) -> void:
	var c := Vector3(0, 0, -280)
	C1._skirt(h, c, Color(0.03, 0.14, 0.24), 210.0) # Shimmering deep twilight sea!
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(72, 1.0, 56), TexFactory.get_material("cove_sand", Vector3(14, 11, 1)))
	C1._bounds(h, c, 70.0, 54.0)
	# Dock wooden railings framing the pier perimeter!
	for rx in range(-32, 36, 8):
		if absi(rx) > 5:
			h._place(H_PATH + "fence.gltf", c + Vector3(rx, 0, -26.8), 0.0, 1.15)
			h._place(H_PATH + "fence.gltf", c + Vector3(rx, 0, 26.8), 0.0, 1.15)
	for rz in range(-22, 24, 8):
		h._place(H_PATH + "fence.gltf", c + Vector3(-34.8, 0, rz), 90.0, 1.15)
		h._place(H_PATH + "fence.gltf", c + Vector3(34.8, 0, rz), 90.0, 1.15)

	# Pier pillars, lanterns, explosive cannon kegs & shipwrecks
	for px in [-20.0, 20.0]:
		for pz in [-14.0, 0.0, 14.0]:
			h._place(D_PATH + "pillar_decorated.gltf.glb", c + Vector3(px, 0, pz), 0.0, 1.15)
	h._make_lantern_light(c + Vector3(-8, 2.2, 14), Color(0.32, 0.88, 1.0), 3.0, 18.0, false)
	h._make_lantern_light(c + Vector3(8, 2.2, -12), Color(1.0, 0.72, 0.28), 3.0, 18.0, false)
	C1._cask(h, c + Vector3(-5.0, 0, 4.0))
	C1._cask(h, c + Vector3(5.0, 0, -2.0))
	C1._cask(h, c + Vector3(0.0, 0, -8.0))
	h._place(H_PATH + "coffin_decorated.gltf", c + Vector3(-24, 0, -10), 25.0, 1.2)
	h._place(H_PATH + "coffin_decorated.gltf", c + Vector3(24, 0, 8), -20.0, 1.2)
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 28.0, Color(0.42, 0.90, 1.0), 40))

	# Pirate Skeleton Crew + Captain Dreadhollow Boss (drops Sunbell Shard #3!)
	C1._enemy(h, "cv_1", "Deckhand Bone", "skeleton_rogue", "cove", c + Vector3(-8.0, 1.0, 10.0), 170, 45.0, 16.0, false, false, false, false, "", 19, 85, 48)
	C1._enemy(h, "cv_2", "Corsair Gunner", "skeleton_rogue", "cove", c + Vector3(8.0, 1.0, 8.0), 155, 38.0, 14.0, false, false, false, true, "", 20, 88, 50)
	C1._enemy(h, "cv_3", "Sea Wraith", "wraith", "cove", c + Vector3(14.0, 1.0, -6.0), 185, 52.0, 18.0, true, false, false, true, "", 20, 96, 56)
	h._active_boss_ch3 = C1._enemy(h, "ch3_boss_corsair", "Captain Dreadhollow", "boss_corsair", "cove", c + Vector3(0, 1.5, -15.0), 980, 115.0, 34.0, false, true, false, false, "", 28, 540, 420)

	# 2 Secrets in Cove
	C1._cracked_wall(h, "cv_cracked_smuggler", c + Vector3(-28.0, 0, 2.0), 90.0)
	C1._chest(h, "cv_secret_chest", c + Vector3(-31.5, 0, 2.0), true, 90.0)
	C1._secret(h, "cove", c + Vector3(-31.5, 0, 2.0))
	C1._chest(h, "cv_east_chest", c + Vector3(26.0, 0, -14.0), true, 180.0)
	C1._secret(h, "cove", c + Vector3(26.0, 0, -14.0))
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(-12.0, 0, 16.0), 0.0, 1.15)
	C1._prop(h, c + Vector3(-12.0, 1.0, 16.0), "lore_lore_09_cove", "[E] Read: Log of Salt & Ghostlight")

	h._make_portal(c + Vector3(0, 1.5, 24.5), "sanctuary", "[E] Ashen Village", Color(1.0, 0.72, 0.28), "cove")
	h._make_portal(c + Vector3(0, 1.5, -24.5), "lab", "[E] Vaelor's Lab", Color(0.45, 0.85, 1.0), "cove")


# ==================== CHAPTER 4: VAELOR'S CLOCKWORK LAB (72x56 — MIRROR PUZZLE!) ====================
static func _build_lab(h: Node3D) -> void:
	var c := Vector3(140, 0, -280)
	C1._skirt(h, c, Color(0.05, 0.05, 0.11), 210.0)
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(72, 1.0, 56), TexFactory.get_material("lab_brass_tile", Vector3(14, 11, 1)))
	C1._bounds(h, c, 70.0, 54.0)
	C1._wall_line(h, c + Vector3(-32, 0, -26.5), Vector3(1, 0, 0), 17, 0.0)
	C1._wall_line(h, c + Vector3(-34.5, 0, -22.0), Vector3(0, 0, 1), 12, 90.0)
	C1._wall_line(h, c + Vector3(34.5, 0, -22.0), Vector3(0, 0, 1), 12, -90.0)

	# Glowing alchemy laboratory atmosphere
	for lx in [-18.0, 18.0]:
		h._place(D_PATH + "table_long_tablecloth_decorated_A.gltf.glb", c + Vector3(lx, 0, 8.0), 90.0, 1.15)
		h._place(D_PATH + "shelf_large.gltf.glb", c + Vector3(lx, 0, -18.0), 0.0, 1.2)
		h._make_lantern_light(c + Vector3(lx, 2.2, 0.0), Color(0.40, 0.86, 1.0), 3.2, 18.0, false)
	C1._cask(h, c + Vector3(-7.0, 0, 2.0))
	C1._cask(h, c + Vector3(7.0, 0, 2.0))
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 28.0, Color(0.42, 0.88, 1.0), 42))

	# Shadowborn-signature Looking Glass Mirror Puzzle!
	_mirror(h, "lab_mirror_west", c + Vector3(-12.0, 0, -4.0), 0, 1)
	_mirror(h, "lab_mirror_east", c + Vector3(12.0, 0, -4.0), 2, 3)

	# Lab Guards + Lord Malcor Vaelor Boss (drops Sunbell Shard #4 & Act II Twist!)
	C1._enemy(h, "lb_1", "Clockwork Guard", "skeleton", "lab", c + Vector3(-18.0, 1.0, 2.0), 195, 58.0, 30.0, false, false, false, false, "", 22, 98, 56)
	C1._enemy(h, "lb_2", "Choir Researcher", "wraith", "lab", c + Vector3(18.0, 1.0, 2.0), 195, 55.0, 20.0, true, false, false, true, "", 22, 105, 60)
	h._active_boss_ch4 = C1._enemy(h, "ch4_boss_vaelor", "Lord Malcor Vaelor", "boss_vaelor", "lab", c + Vector3(0, 1.5, -14.0), 1120, 125.0, 38.0, false, true, false, false, "", 30, 640, 500)

	C1._chest(h, "lb_west_chest", c + Vector3(-28.0, 0, -12.0), true, 90.0)
	C1._secret(h, "lab", c + Vector3(-28.0, 0, -12.0))
	C1._chest(h, "lb_east_chest", c + Vector3(28.0, 0, -12.0), true, -90.0)
	C1._secret(h, "lab", c + Vector3(28.0, 0, -12.0))
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(0.0, 0, 16.0), 0.0, 1.15)
	C1._prop(h, c + Vector3(0.0, 1.0, 16.0), "lore_lore_10_twist", "[E] Read: Sera's Lullaby")

	h._make_portal(c + Vector3(0, 1.5, 24.5), "cove", "[E] Sunken Cove", Color(0.32, 0.88, 1.0), "lab")
	h._make_portal(c + Vector3(0, 1.5, -24.5), "wastes", "[E] Shattered Wastes (ACT III)", Color(1.0, 0.38, 0.16), "lab")


static func _mirror(h: Node3D, mid: String, pos: Vector3, start_step: int, goal_step: int) -> void:
	var m := Area3D.new()
	m.set_script(MirrorScript)
	m.position = pos
	m.setup(mid, start_step, goal_step)
	C1._zr(h).add_child(m)
