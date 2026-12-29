class_name Chapter5Builder
extends RefCounted

## Builds Act III — Chapter 5 (The Shattered Wastes & Hollow Choir Core):
##   - Zone 5A: Shattered Wastes (76x58 — Path of Fire lava tiles, Void elites, Odyssey Mythic chest!)
##   - Zone 5B: Hollow Choir Core (44x44 — Final Boss: The Hollow Sovereign -> Shard #5 & Dual Endings!)

const D_PATH := "res://assets/models/kaykit/dungeon/"
const H_PATH := "res://assets/models/kaykit/halloween/"
const TexFactory := preload("res://scripts/visuals/texture_factory.gd")
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const C1 := preload("res://scripts/world/zones/chapter1_builder.gd")
const FireTileScript := preload("res://scripts/world/props/fire_tile.gd")


static func build_all(host: Node3D) -> void:
	host._build_target_zone = "wastes"
	_build_wastes(host)
	host._build_target_zone = "choir_core"
	_build_choir_core(host)


# ==================== ZONE 5A: SHATTERED WASTES (76x58 — PATH OF FIRE!) ====================
static func _build_wastes(h: Node3D) -> void:
	var c := Vector3(0, 0, -420)
	C1._skirt(h, c, Color(0.24, 0.06, 0.03), 220.0) # Smoldering lava horizon skirt!
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(76, 1.0, 58), TexFactory.get_material("sanctum_stone", Vector3(14, 12, 1)))
	C1._bounds(h, c, 74.0, 56.0)
	# Perimeter ruined walls, dead trees & jagged obsidian pillars!
	C1._wall_line(h, c + Vector3(-34, 0, -27.5), Vector3(1, 0, 0), 18, 0.0)
	C1._wall_line(h, c + Vector3(-36.5, 0, -22), Vector3(0, 0, 1), 12, 90.0)
	C1._wall_line(h, c + Vector3(36.5, 0, -22), Vector3(0, 0, 1), 12, -90.0)
	for pp in [Vector3(-12, 0, -14), Vector3(12, 0, -14), Vector3(-12, 0, 10), Vector3(12, 0, 10)]:
		h._place(D_PATH + "pillar_decorated.gltf.glb", c + pp, 0.0, 1.25)
	for tp in [Vector3(-24, 0, 12), Vector3(24, 0, 12), Vector3(-24, 0, -18), Vector3(24, 0, -18)]:
		h._place(H_PATH + "tree_dead_large_decorated.gltf", c + tp, randf_range(0, 360), 1.35)

	# Path of Fire rhythmic gauntlet along the central bridge!
	for i in range(6):
		var z_off := 12.0 - float(i) * 4.8
		_fire_tile(h, c + Vector3(-2.4, 0, z_off), float(i) * 0.45)
		_fire_tile(h, c + Vector3(2.4, 0, z_off), float(i) * 0.45 + 1.2)

	for bp in [Vector3(-18, 0, -14), Vector3(18, 0, -14), Vector3(-18, 0, 14), Vector3(18, 0, 14)]:
		h._place(D_PATH + "torch_lit.gltf.glb", c + bp, 0.0, 1.35)
		h._make_lantern_light(c + bp + Vector3(0, 1.8, 0), Color(1.0, 0.38, 0.14), 3.6, 18.0, true)
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 32.0, Color(1.0, 0.48, 0.22), 46))

	C1._enemy(h, "ws_1", "Ash Revenant", "wraith", "wastes", c + Vector3(-14.0, 1.0, 0.0), 220, 58.0, 22.0, true, false, false, true, "", 24, 118, 68)
	C1._enemy(h, "ws_2", "Choir Knight", "skeleton", "wastes", c + Vector3(14.0, 1.0, 0.0), 235, 62.0, 32.0, false, false, false, false, "", 24, 122, 72)
	C1._chest(h, "ws_odyssey_chest", c + Vector3(26.0, 0, -10.0), true, -90.0)
	C1._secret(h, "wastes", c + Vector3(26.0, 0, -10.0))
	C1._cracked_wall(h, "ws_cracked_west", c + Vector3(-28.0, 0, -8.0), 90.0)
	C1._chest(h, "ws_secret_chest", c + Vector3(-32.0, 0, -8.0), true, 90.0)
	C1._secret(h, "wastes", c + Vector3(-32.0, 0, -8.0))
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(-10.0, 0, 18.0), 0.0, 1.15)
	C1._prop(h, c + Vector3(-10.0, 1.0, 18.0), "lore_lore_11_wastes", "[E] Read: Surveyor's Last Entry")

	h._make_portal(c + Vector3(0, 1.5, 25.5), "lab", "[E] Vaelor's Lab", Color(0.45, 0.85, 1.0), "wastes")
	h._make_portal(c + Vector3(0, 1.5, -25.5), "choir_core", "[E] Hollow Choir Core (FINAL BOSS)", Color(0.92, 0.22, 1.0), "wastes")


# ==================== ZONE 5B: HOLLOW CHOIR CORE (44x44 — FINAL BOSS!) ====================
static func _build_choir_core(h: Node3D) -> void:
	var c := Vector3(140, 0, -420)
	C1._skirt(h, c, Color(0.05, 0.02, 0.09), 200.0)
	C1._floor(h, c + Vector3(0, -0.5, 0), Vector3(44, 1.0, 44), TexFactory.get_material("sanctum_stone", Vector3(10, 10, 1)))
	C1._bounds(h, c, 42.0, 42.0)
	C1._wall_line(h, c + Vector3(-18, 0, -20.2), Vector3(1, 0, 0), 10, 0.0)
	C1._wall_line(h, c + Vector3(-20.5, 0, -16.0), Vector3(0, 0, 1), 9, 90.0)
	C1._wall_line(h, c + Vector3(20.5, 0, -16.0), Vector3(0, 0, 1), 9, -90.0)
	for i in range(8):
		var a := float(i) * TAU / 8.0 + 0.4
		h._place(D_PATH + "pillar_decorated.gltf.glb", c + Vector3(cos(a) * 15.5, 0, sin(a) * 15.5), 0.0, 1.45)
	for bp in [Vector3(-11, 0, -11), Vector3(11, 0, -11), Vector3(-11, 0, 10), Vector3(11, 0, 10)]:
		h._place(D_PATH + "torch_lit.gltf.glb", c + bp, 0.0, 1.4)
		h._make_lantern_light(c + bp + Vector3(0, 1.8, 0), Color(0.86, 0.28, 1.0), 4.0, 20.0, true)
	C1._zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 2.0, 0), 18.0, Color(0.88, 0.36, 1.0), 48))

	h._active_boss_ch5 = C1._enemy(h, "ch5_boss_sovereign", "The Hollow Sovereign", "boss_sovereign", "choir_core", c + Vector3(0, 1.5, -4.5), 1450, 140.0, 40.0, false, true, false, false, "", 34, 900, 800)
	h._make_portal(c + Vector3(0, 1.5, 18.0), "sanctuary", "[E] Ashen Village", Color(1.0, 0.72, 0.28), "choir_core")


static func _fire_tile(h: Node3D, pos: Vector3, offset: float) -> void:
	var ft := Area3D.new()
	ft.set_script(FireTileScript)
	ft.phase_offset = offset
	ft.position = pos
	C1._zr(h).add_child(ft)
