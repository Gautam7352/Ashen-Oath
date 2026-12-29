class_name Chapter2Builder
extends RefCounted

## Builds Chapter 2 — The Blighted Abbey & Mire (Act I Finale):
##   - Zone 2A: Sunken Mire (72x58 — toxic poison pools, Swamp Hag mini-boss -> Abbey Key, 2 secrets!)
##   - Zone 2B: Ruined Cloister (72x58 — Weeping Statue gaze-freeze puzzle, twin wings, 2 secrets!)
##   - Zone 2C: Brood Bell Tower (42x42 — The Brood Matriarch emerald 3-phase boss -> Sunbell Shard #2!)

const D_PATH := "res://assets/models/kaykit/dungeon/"
const H_PATH := "res://assets/models/kaykit/halloween/"

const TexFactory := preload("res://scripts/visuals/texture_factory.gd")
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const C1 := preload("res://scripts/world/zones/chapter1_builder.gd")
const PoisonPoolScript := preload("res://scripts/world/props/poison_pool.gd")
const GazeStatueScript := preload("res://scripts/world/props/gaze_statue.gd")


static func build_all(host: Node3D) -> void:
	host._build_target_zone = "swamp"
	_build_swamp(host)
	host._build_target_zone = "abbey"
	_build_abbey(host)
	host._build_target_zone = "bell_tower"
	_build_bell_tower(host)


# ==================== ZONE 2A: SUNKEN MIRE (72x58) ====================
static func _build_swamp(h: Node3D) -> void:
	var c := Vector3(0, 0, -140)
	C1._skirt(h, c, Color(0.04, 0.08, 0.06), 210.0)
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(72, 1.0, 58), TexFactory.get_material("graveyard_grass", Vector3(13, 11, 1)))
	# Raised timber boardwalk spine & wings
	C1._floor(h, c + Vector3(0, -0.44, 0), Vector3(5.5, 1.0, 52), TexFactory.get_material("wood", Vector3(2, 14, 1)))
	C1._floor(h, c + Vector3(0, -0.44, -6), Vector3(54, 1.0, 5.0), TexFactory.get_material("wood", Vector3(14, 2, 1)))
	C1._bounds(h, c, 70.0, 56.0)

	# Toxic emerald poison pools flanking the boardwalk!
	for pp in [Vector3(-9, 0, 8), Vector3(9, 0, 6), Vector3(-11, 0, -14), Vector3(12, 0, -14), Vector3(18, 0, 6), Vector3(-18, 0, 8)]:
		_poison_pool(h, c + pp, 3.6)

	for tp in [Vector3(-28, 0, -22), Vector3(28, 0, -22), Vector3(-28, 0, 20), Vector3(28, 0, 20), Vector3(-15, 0, 16), Vector3(15, 0, 16)]:
		h._place(H_PATH + "tree_dead_large_decorated.gltf", c + tp, randf_range(0, 360), 1.35)
		h._place(H_PATH + "pumpkin_yellow_jackolantern.gltf", c + tp + Vector3(2.2, 0, 1.5), 20.0, 1.1)

	h._make_lantern_light(c + Vector3(-5, 2.2, 18), Color(0.32, 0.96, 0.56), 2.8, 16.0, false)
	h._place(H_PATH + "post_lantern.gltf", c + Vector3(-5, 0, 18), 0.0, 1.0)
	h._make_lantern_light(c + Vector3(5, 2.2, -16), Color(0.32, 0.96, 0.56), 2.8, 16.0, false)
	h._place(H_PATH + "post_lantern.gltf", c + Vector3(5, 0, -16), 0.0, 1.0)
	C1._prop(h, c + Vector3(-5.0, 1.0, 21.0), "shrine", "[E] Healing Shrine")
	h._place(H_PATH + "shrine.gltf", c + Vector3(-5.0, 0, 21.0), 30.0, 1.2)
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.6, 0), 28.0, Color(0.35, 0.98, 0.58), 44))

	# Enemies: Blighted Skeletons, Wraiths, Archers + Swamp Hag Mini-Boss (drops Abbey Key!)
	C1._enemy(h, "sw_1", "Mire Stalker", "skeleton_rogue", "swamp", c + Vector3(2.5, 1.0, 12.0), 140, 42.0, 16.0, false, false, false, false, "", 16, 65, 36)
	C1._enemy(h, "sw_2", "Bog Archer", "skeleton_rogue", "swamp", c + Vector3(-2.5, 1.0, 4.0), 125, 35.0, 12.0, false, false, false, true, "", 16, 68, 38)
	C1._enemy(h, "sw_3", "Marsh Wraith", "wraith", "swamp", c + Vector3(16.0, 1.0, -6.0), 160, 50.0, 18.0, true, false, false, true, "", 18, 82, 46)
	C1._enemy(h, "sw_miniboss", "Swamp Hag", "wraith", "swamp", c + Vector3(-21.0, 1.2, -6.0), 300, 72.0, 20.0, true, false, true, true, "abbey_key", 20, 165, 130)
	C1._cask(h, c + Vector3(0.0, 0, -2.0))
	C1._cask(h, c + Vector3(-16.0, 0, -5.0))

	# Secrets in Mire (2)
	C1._cracked_wall(h, "sw_cracked_west", c + Vector3(-29.0, 0, 8.0), 90.0)
	C1._chest(h, "sw_secret_chest", c + Vector3(-32.5, 0, 8.0), true, 90.0)
	C1._secret(h, "swamp", c + Vector3(-32.5, 0, 8.0))
	C1._chest(h, "sw_east_chest", c + Vector3(25.0, 0, -14.0), true, 180.0)
	C1._secret(h, "swamp", c + Vector3(25.0, 0, -14.0))
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(14.0, 0, 12.0), -45.0, 1.15)
	C1._prop(h, c + Vector3(14.0, 1.0, 12.0), "lore_lore_07_abbey", "[E] Read: Sister Maren's Note")

	# Gate to Ruined Cloister (requires Abbey Key) — FLANKED BY SOLID FENCES!
	C1._solid_fence(h, c + Vector3(-19.0, 0, -20.5), Vector3(34.0, 3.2, 0.8), 0.0)
	C1._solid_fence(h, c + Vector3(19.0, 0, -20.5), Vector3(34.0, 3.2, 0.8), 0.0)
	h._place(H_PATH + "crypt.gltf", c + Vector3(0, 0, -25.5), 0.0, 1.35)
	C1._gate(h, "abbey_gate", "abbey_key", 0, "Blighted Abbey Gate", c + Vector3(0, 0, -20.5), 0.0)
	C1._prop(h, c + Vector3(0, 1.0, -19.0), "gate_abbey_gate", "[E] Unlock Abbey (Abbey Key)")
	h._make_portal(c + Vector3(0, 1.5, 25.5), "sanctuary", "[E] Ashen Village", Color(1.0, 0.72, 0.28), "swamp")
	h._make_portal(c + Vector3(0, 1.5, -24.0), "abbey", "[E] Ruined Cloister", Color(0.32, 0.96, 0.62), "swamp")


# ==================== ZONE 2B: RUINED CLOISTER (72x58 — WEEPING STATUES!) ====================
static func _build_abbey(h: Node3D) -> void:
	var c := Vector3(140, 0, -140)
	C1._skirt(h, c, Color(0.05, 0.06, 0.08), 210.0)
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(72, 1.0, 58), TexFactory.get_material("crypt_stone", Vector3(14, 12, 1)))
	C1._bounds(h, c, 70.0, 56.0)
	C1._wall_line(h, c + Vector3(-32, 0, -27.5), Vector3(1, 0, 0), 17, 0.0)
	C1._wall_line(h, c + Vector3(-34.5, 0, -23.0), Vector3(0, 0, 1), 12, 90.0)
	C1._wall_line(h, c + Vector3(34.5, 0, -23.0), Vector3(0, 0, 1), 12, -90.0)
	h._place(D_PATH + "wall_doorway.glb", c + Vector3(0, 0, -27.2), 0.0, 1.25)

	for px in [-14.0, 14.0]:
		for pz in [-14.0, 0.0, 14.0]:
			h._place(D_PATH + "pillar_decorated.gltf.glb", c + Vector3(px, 0, pz), 0.0, 1.2)
	h._make_lantern_light(c + Vector3(0, 2.5, 0), Color(0.85, 0.92, 0.55), 3.0, 22.0, false)
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 28.0, Color(0.88, 0.95, 0.62), 38))

	# Shadowborn-signature Weeping Statues (freeze when you look at them!)
	_gaze_statue(h, c + Vector3(-9.0, 1.0, -4.0))
	_gaze_statue(h, c + Vector3(9.0, 1.0, -4.0))
	_gaze_statue(h, c + Vector3(0.0, 1.0, -14.0))

	C1._enemy(h, "ab_1", "Abbey Zealot", "skeleton", "abbey", c + Vector3(-20.0, 1.0, 4.0), 155, 52.0, 26.0, false, false, false, false, "", 18, 72, 40)
	C1._enemy(h, "ab_2", "Cloister Wraith", "wraith", "abbey", c + Vector3(20.0, 1.0, 4.0), 165, 52.0, 18.0, true, false, false, true, "", 19, 86, 48)
	C1._chest(h, "ab_west_chest", c + Vector3(-26.0, 0, -14.0), true, 90.0)
	C1._secret(h, "abbey", c + Vector3(-26.0, 0, -14.0))
	C1._chest(h, "ab_east_chest", c + Vector3(26.0, 0, -14.0), true, -90.0)
	C1._secret(h, "abbey", c + Vector3(26.0, 0, -14.0))

	h._make_portal(c + Vector3(0, 1.5, 25.5), "swamp", "[E] Sunken Mire", Color(0.32, 0.96, 0.62), "abbey")
	h._make_portal(c + Vector3(0, 1.5, -25.0), "bell_tower", "[E] Brood Bell Tower (BOSS)", Color(0.95, 0.85, 0.25), "abbey")


# ==================== ZONE 2C: BROOD BELL TOWER (42x42 — CHAPTER 2 BOSS!) ====================
static func _build_bell_tower(h: Node3D) -> void:
	var c := Vector3(280, 0, -140)
	C1._skirt(h, c, Color(0.03, 0.06, 0.05), 180.0)
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(42, 1.0, 42), TexFactory.get_material("sanctum_stone", Vector3(9, 9, 1)))
	C1._bounds(h, c, 40.0, 40.0)
	C1._wall_line(h, c + Vector3(-16, 0, -19.2), Vector3(1, 0, 0), 9, 0.0)
	C1._wall_line(h, c + Vector3(-19.5, 0, -15.0), Vector3(0, 0, 1), 8, 90.0)
	C1._wall_line(h, c + Vector3(19.5, 0, -15.0), Vector3(0, 0, 1), 8, -90.0)
	for i in range(6):
		var a := float(i) * TAU / 6.0 + 0.52
		h._place(D_PATH + "pillar_decorated.gltf.glb", c + Vector3(cos(a) * 14.5, 0, sin(a) * 14.5), 0.0, 1.35)
	for bp in [Vector3(-10, 0, -10), Vector3(10, 0, -10), Vector3(-10, 0, 9), Vector3(10, 0, 9)]:
		h._place(D_PATH + "torch_lit.gltf.glb", c + bp, 0.0, 1.35)
		h._make_lantern_light(c + bp + Vector3(0, 1.8, 0), Color(0.28, 0.96, 0.48), 3.8, 18.0, true)
	C1._cask(h, c + Vector3(-8.0, 0, 0.0))
	C1._cask(h, c + Vector3(8.0, 0, 0.0))
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 17.0, Color(0.32, 0.98, 0.55), 36))

	var boss := C1._enemy(h, "ch2_boss_matriarch", "The Brood Matriarch", "boss_matriarch", "bell_tower", c + Vector3(0, 1.5, -4.0), 820, 110.0, 32.0, false, true, false, false, "", 26, 460, 340)
	h._active_boss_ch2 = boss
	h._make_portal(c + Vector3(0, 1.5, 17.5), "sanctuary", "[E] Ashen Village", Color(1.0, 0.72, 0.28), "bell_tower")


static func _poison_pool(h: Node3D, pos: Vector3, r: float) -> void:
	var p := Area3D.new()
	p.set_script(PoisonPoolScript)
	p.radius = r
	p.position = pos
	C1._zr(h).add_child(p)


static func _gaze_statue(h: Node3D, pos: Vector3) -> void:
	var st := CharacterBody3D.new()
	st.set_script(GazeStatueScript)
	st.position = pos
	C1._zr(h).add_child(st)
