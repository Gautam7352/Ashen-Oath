class_name Chapter1Builder
extends RefCounted

## Builds the 3-4x larger interconnected Chapter 1 world matching docs/level-design-and-interactivity.md:
##   - Ashen Village (36x30 Hub w/ Broken Sunbell, Bram, Vespera, Pip, Training Dummy, Healing Shrine)
##   - Old Graveyard & Chapel Ruins (76x62 — 6 wings, 14+ enemies, Bell-Keeper mini-boss, Ser Tomas cage,
##     Hungry Well, Sword in the Stone, Cracked Wall secret, Explosive Casks, Lore Stones, Gold Chests!)
##   - Abandoned Crypt (84x66 — 7 wings, 15+ enemies incl. Archers/Cultists/Wraiths, Spike Traps,
##     Twin Brazier Seal Door, Sliding Bookcase, Sarcophagus Secret, Ossuary Lich mini-boss, Lore Notes!)
##   - Warden's Sanctum (40x40 — 3-Phase Crypt Warden Cathedral!)

const D_PATH := "res://assets/models/kaykit/dungeon/"
const H_PATH := "res://assets/models/kaykit/halloween/"

const TexFactory := preload("res://scripts/visuals/texture_factory.gd")
const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const EnemyAIScript := preload("res://scripts/ai/enemy_ai.gd")
const EnemyRigScript := preload("res://scripts/visuals/enemy_rig.gd")
const InteractableScript := preload("res://scripts/world/interactable.gd")
const BreakableScript := preload("res://scripts/world/breakable_prop.gd")
const LockedGateScript := preload("res://scripts/world/props/locked_gate.gd")
const ExplosiveCaskScript := preload("res://scripts/world/props/explosive_cask.gd")
const SpikeTrapScript := preload("res://scripts/world/props/spike_trap.gd")
const CrackedWallScript := preload("res://scripts/world/props/cracked_wall.gd")
const TreasureChestScript := preload("res://scripts/world/props/treasure_chest.gd")
const BrazierScript := preload("res://scripts/world/props/brazier_interact.gd")
const TrainingDummyScript := preload("res://scripts/world/props/training_dummy.gd")


static func build_all(host: Node3D) -> void:
	host._build_target_zone = "sanctuary"
	_build_village(host)
	host._build_target_zone = "courtyard"
	_build_graveyard(host)
	host._build_target_zone = "nave"
	_build_crypt(host)
	host._build_target_zone = "sanctum"
	_build_sanctum(host)


static func _zr(h: Node3D) -> Node3D:
	return h.get_zone_root(h._build_target_zone)


# ==================== ZONE 0: ASHEN VILLAGE (36x30) ====================
static func _build_village(h: Node3D) -> void:
	var c := Vector3(0, 0, 0)
	_skirt(h, c, Color(0.06, 0.07, 0.09), 180.0)
	_floor(h, c + Vector3(0, -0.5, 0), Vector3(36, 1.0, 30), TexFactory.get_material("cobble", Vector3(9, 7, 1)))
	_bounds(h, c, 35.0, 29.0)

	# Perimeter walls & grand archway exit
	_wall_line(h, c + Vector3(-16, 0, -14.5), Vector3(1, 0, 0), 9, 0.0)
	_wall_line(h, c + Vector3(-17.4, 0, -11), Vector3(0, 0, 1), 6, 90.0)
	_wall_line(h, c + Vector3(17.4, 0, -11), Vector3(0, 0, 1), 6, -90.0)
	h._place(D_PATH + "wall_doorway.glb", c + Vector3(0, 0, -14.3), 0.0, 1.2)
	h._make_lantern_light(c + Vector3(-3.4, 2.5, -13.6), Color(1.0, 0.62, 0.20), 2.5)
	h._make_lantern_light(c + Vector3(3.4, 2.5, -13.6), Color(1.0, 0.62, 0.20), 2.5)

	# Centerpiece: Village Ember + Broken Sunbell Monument (toned candle bloom)
	h._place(H_PATH + "candle_triple.gltf", c + Vector3(0, 0, 0), 0.0, 1.55)
	h._place(H_PATH + "skull_candle.gltf", c + Vector3(-1.0, 0, -0.4), 20.0, 1.0)
	h._make_lantern_light(c + Vector3(0, 0.8, 0), Color(1.0, 0.56, 0.16), 2.8, 16.0, true)
	h._place(H_PATH + "bench_decorated.gltf", c + Vector3(-3.2, 0, 1.8), 55.0, 1.0)
	h._place(H_PATH + "bench_decorated.gltf", c + Vector3(3.2, 0, 1.8), -55.0, 1.0)
	h._place(H_PATH + "arch.gltf", c + Vector3(0, 0, -4.5), 0.0, 1.15) # Broken Sunbell frame

	# West Smithy Wing: Bram + Anvil + Training Dummy
	_npc(h, c + Vector3(-9.5, 0, -3.5), "npc_smith", 1.1)
	h._place(D_PATH + "table_medium_decorated_A.gltf.glb", c + Vector3(-12.2, 0, -3.8), 90.0, 1.05)
	h._place(D_PATH + "sword_shield_gold.gltf.glb", c + Vector3(-12.4, 0, -6.2), 35.0, 1.35)
	h._place(D_PATH + "coin_stack_large.gltf.glb", c + Vector3(-11.0, 0, -2.0), 0.0, 1.2)
	h._place(H_PATH + "post_lantern.gltf", c + Vector3(-7.6, 0, -5.2), 0.0, 1.0)
	h._make_lantern_light(c + Vector3(-7.6, 2.4, -5.2), Color(1.0, 0.68, 0.24), 2.8, 14.0, false)
	_prop(h, c + Vector3(-8.5, 1.0, -3.2), "npc_bram", "[E] Talk to Bram (Smith)")

	var dummy := StaticBody3D.new()
	dummy.set_script(TrainingDummyScript)
	dummy.position = c + Vector3(-11.5, 1.0, 4.5)
	_zr(h).add_child(dummy)

	# East Mystic Terrace: Vespera + Codex Lectern + Memorial Graves
	_npc(h, c + Vector3(9.5, 0, -3.5), "npc_mystic", -1.1)
	h._place(H_PATH + "shrine_candles.gltf", c + Vector3(12.4, 0, -4.0), -30.0, 1.3)
	h._place(D_PATH + "shelf_small_candles.gltf.glb", c + Vector3(13.0, 0, -7.2), -90.0, 1.2)
	h._place(H_PATH + "post_lantern.gltf", c + Vector3(7.6, 0, -5.2), 0.0, 1.0)
	h._make_lantern_light(c + Vector3(7.6, 2.4, -5.2), Color(0.72, 0.42, 1.0), 2.8, 14.0, false)
	_prop(h, c + Vector3(8.5, 1.0, -3.2), "npc_vespera", "[E] Talk to Vespera (Mystic)")
	_prop(h, c + Vector3(11.5, 1.0, 3.0), "lore_lore_01_dimming", "[E] Read: The Dimming")
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(11.5, 0, 3.0), -90.0, 1.2)

	# Pip the Lantern-Bearer (living human cartographer using Rogue.glb!)
	_npc(h, c + Vector3(4.2, 0, -9.2), "npc_pip", -0.6)
	_prop(h, c + Vector3(3.8, 1.0, -8.5), "npc_pip", "[E] Talk to Pip (Hints)")

	# Healing Shrine Fountain
	h._place(H_PATH + "shrine.gltf", c + Vector3(-5.8, 0, 6.8), 45.0, 1.35)
	h._make_lantern_light(c + Vector3(-5.8, 1.4, 6.8), Color(0.28, 0.96, 0.72), 2.4, 10.0, false)
	_zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(-5.8, 1.4, 6.8), 1.3, Color(0.32, 0.98, 0.78), 18))
	_prop(h, c + Vector3(-5.2, 1.0, 6.8), "shrine", "[E] Healing Shrine")

	# Autumn Trees, Jack-o'-lanterns & Breakables
	h._place(H_PATH + "tree_pine_orange_large.gltf", c + Vector3(-14.5, 0, -10.5), 20.0, 1.35)
	h._place(H_PATH + "tree_pine_yellow_large.gltf", c + Vector3(14.5, 0, -10.2), -35.0, 1.35)
	h._place(H_PATH + "tree_pine_orange_medium.gltf", c + Vector3(14.2, 0, 8.8), 10.0, 1.25)
	h._place(H_PATH + "tree_pine_yellow_medium.gltf", c + Vector3(-14.2, 0, 9.2), 25.0, 1.2)
	h._place(H_PATH + "pumpkin_orange_jackolantern.gltf", c + Vector3(-2.6, 0, -11.4), 25.0, 1.15)
	h._place(H_PATH + "pumpkin_yellow_jackolantern.gltf", c + Vector3(2.6, 0, -11.4), -20.0, 1.1)
	_crate(h, c + Vector3(8.5, 0, 8.0), false)
	_crate(h, c + Vector3(9.7, 0, 7.6), true)
	_zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 14.0, Color(1.0, 0.82, 0.36), 34))

	h._make_portal(c + Vector3(0, 1.5, -13.5), "courtyard", "[E] Old Graveyard", Color(0.35, 0.82, 1.0), "sanctuary")


# ==================== ZONE 1: OLD GRAVEYARD & CHAPEL RUINS (76x62 — 6 AREAS, 3 SECRETS!) ====================
static func _build_graveyard(h: Node3D) -> void:
	var c := Vector3(140, 0, 0)
	_skirt(h, c, Color(0.05, 0.07, 0.06), 220.0)
	_floor(h, c + Vector3(0, -0.5, 0), Vector3(76, 1.0, 62), TexFactory.get_material("graveyard_grass", Vector3(14, 12, 1)))
	# Winding main cobblestone spine + cross wings to NW Chapel, NE Orchard, SW Cage, SE Sword Clearing!
	_floor(h, c + Vector3(0, -0.46, 0), Vector3(6.5, 1.0, 56), TexFactory.get_material("cobble", Vector3(2, 14, 1)))
	_floor(h, c + Vector3(0, -0.46, -12), Vector3(62, 1.0, 5.5), TexFactory.get_material("cobble", Vector3(14, 2, 1)))
	_floor(h, c + Vector3(0, -0.46, 14), Vector3(58, 1.0, 5.0), TexFactory.get_material("cobble", Vector3(12, 2, 1)))
	_bounds(h, c, 74.0, 60.0)

	# Perimeter Cemetery Fences
	for fx in range(-32, 36, 8):
		if absi(fx) > 5:
			h._place(H_PATH + ("fence_broken.gltf" if fx == 16 else "fence.gltf"), c + Vector3(fx, 0, -29.8), 0.0, 1.15)
			h._place(H_PATH + "fence.gltf", c + Vector3(fx, 0, 29.8), 0.0, 1.15)

	# ---- SOUTH ENTRY ----
	h._place(H_PATH + "arch_gate.gltf", c + Vector3(0, 0, 28.5), 0.0, 1.25)
	h._place(H_PATH + "shrine.gltf", c + Vector3(-5.5, 0, 22.0), 35.0, 1.25)
	_prop(h, c + Vector3(-5.2, 1.0, 22.0), "shrine", "[E] Healing Shrine")
	h._make_lantern_light(c + Vector3(-5.5, 1.4, 22.0), Color(0.32, 0.96, 0.72), 2.4, 10.0, false)
	h._place(H_PATH + "post_lantern.gltf", c + Vector3(4.5, 0, 22.0), 0.0, 1.0)
	h._make_lantern_light(c + Vector3(4.5, 2.4, 22.0), Color(1.0, 0.72, 0.28), 2.8, 14.0, false)
	_crate(h, c + Vector3(6.5, 0, 20.5), false)
	_crate(h, c + Vector3(7.6, 0, 20.8), true)
	_enemy(h, "gy_entry_1", "Grave Stalker", "skeleton_rogue", "courtyard", c + Vector3(-3.0, 1.0, 16.0), 95, 35.0, 12.0, false, false, false, false, "", 11, 44, 24)
	_enemy(h, "gy_entry_2", "Crypt Skeleton", "skeleton", "courtyard", c + Vector3(3.5, 1.0, 15.0), 115, 45.0, 20.0, false, false, false, false, "", 12, 48, 25)

	# ---- CENTRAL CROSSROADS & SECRET #2: THE HUNGRY WELL (distinct mossy stone well visual!) ----
	_build_well_visual(h, c + Vector3(-4.8, 0, 1.5))
	h._make_lantern_light(c + Vector3(-4.8, 1.5, 1.5), Color(0.32, 0.85, 1.0), 2.0, 9.0, false)
	_prop(h, c + Vector3(-4.8, 1.0, 1.5), "hungry_well", "[E] Hungry Well (50g)")
	_secret(h, "courtyard", c + Vector3(-4.8, 0, 1.5))
	_enemy(h, "gy_mid_1", "Crypt Skeleton", "skeleton", "courtyard", c + Vector3(2.5, 1.0, 3.0), 120, 48.0, 22.0, false, false, false, false, "", 13, 50, 28)
	_enemy(h, "gy_mid_2", "Skeleton Archer", "skeleton_rogue", "courtyard", c + Vector3(-1.5, 1.0, -3.5), 95, 30.0, 10.0, false, false, false, true, "", 13, 52, 28)
	_cask(h, c + Vector3(1.8, 0, 0.5))
	_cask(h, c + Vector3(-2.0, 0, 5.2))

	# ---- SW WING: SER TOMAS'S LOCKED 4-SIDED CAGE (Side Quest!) ----
	_solid_fence(h, c + Vector3(-26.0, 0, 11.2), Vector3(6.8, 3.0, 0.5), 0.0)
	_solid_fence(h, c + Vector3(-26.0, 0, 16.8), Vector3(6.8, 3.0, 0.5), 0.0)
	_solid_fence(h, c + Vector3(-29.2, 0, 14.0), Vector3(0.5, 3.0, 6.0), 0.0)
	_solid_fence(h, c + Vector3(-23.0, 0, 11.8), Vector3(0.5, 3.0, 1.6), 0.0)
	_solid_fence(h, c + Vector3(-23.0, 0, 16.2), Vector3(0.5, 3.0, 1.6), 0.0)
	_npc(h, c + Vector3(-26.2, 0, 14.0), "npc_tomas", 1.12)
	var cage_gate := _gate(h, "cage_gate", "cage_key", 0, "Ser Tomas's Cage", c + Vector3(-23.0, 0, 14.0), 90.0)
	_prop(h, c + Vector3(-21.2, 1.0, 14.0), "gate_cage_gate", "[E] Unlock Cage (Cage Key)")
	_prop(h, c + Vector3(-25.0, 1.0, 14.0), "npc_tomas", "[E] Talk to Ser Tomas")
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(-18.0, 0, 18.0), 0.0, 1.15)
	_prop(h, c + Vector3(-18.0, 1.0, 18.0), "lore_lore_02_sexton", "[E] Read: Sexton's Ledger")
	_enemy(h, "gy_sw_1", "Bone Guard", "skeleton", "courtyard", c + Vector3(-15.5, 1.0, 13.0), 125, 50.0, 24.0, false, false, false, false, "", 14, 52, 30)

	# ---- SE WING: SECRET #1 — SWORD IN THE STONE ----
	h._place(H_PATH + "shrine_candles.gltf", c + Vector3(26, 0, 14), -90.0, 1.35)
	h._place(D_PATH + "sword_shield_gold.gltf.glb", c + Vector3(26.2, 0.9, 14), 0.0, 1.45)
	h._make_lantern_light(c + Vector3(26, 1.6, 14), Color(1.0, 0.85, 0.25), 3.4, 12.0, false)
	_prop(h, c + Vector3(25.2, 1.0, 14.0), "secret_sword", "[E] Pull Relic Sword", true)
	_secret(h, "courtyard", c + Vector3(25.2, 0, 14.0))
	_chest(h, "gy_se_chest", c + Vector3(22.5, 0, 19.5), false, 180.0)
	_enemy(h, "gy_se_1", "Grave Stalker", "skeleton_rogue", "courtyard", c + Vector3(17.5, 1.0, 13.5), 100, 35.0, 14.0, false, false, false, false, "", 13, 48, 26)
	_enemy(h, "gy_se_2", "Skeleton Archer", "skeleton_rogue", "courtyard", c + Vector3(21.0, 1.0, 16.5), 95, 30.0, 10.0, false, false, false, true, "", 13, 52, 28)

	# ---- NW WING: SUNKEN CHAPEL (MINI-BOSS: BELL-KEEPER GHOUL -> DROPS CHAPEL + CAGE KEYS!) ----
	h._place(H_PATH + "crypt.gltf", c + Vector3(-25, 0, -21), 0.0, 1.4)
	h._place(H_PATH + "post_lantern.gltf", c + Vector3(-19.5, 0, -14.5), 0.0, 1.0)
	h._make_lantern_light(c + Vector3(-19.5, 2.4, -14.5), Color(0.95, 0.42, 0.25), 3.0, 16.0, false)
	_enemy(h, "gy_miniboss_bellkeeper", "Bell-Keeper Ghoul", "skeleton", "courtyard", c + Vector3(-24.0, 1.2, -13.0), 260, 70.0, 26.0, false, false, true, false, "chapel_key", 18, 120, 95)
	_enemy(h, "gy_nw_1", "Crypt Acolyte", "skeleton_rogue", "courtyard", c + Vector3(-18.0, 1.0, -10.5), 105, 35.0, 12.0, false, false, false, true, "", 13, 48, 26)
	_cask(h, c + Vector3(-21.5, 0, -10.0))
	_chest(h, "gy_chapel_chest", c + Vector3(-29.5, 0, -12.0), true, 90.0)

	# ---- NE WING: BONE ORCHARD + SECRET #3 CRACKED WALL ----
	_cask(h, c + Vector3(19.0, 0, -12.0))
	_enemy(h, "gy_ne_1", "Bone Guard", "skeleton", "courtyard", c + Vector3(17.0, 1.0, -14.0), 130, 50.0, 24.0, false, false, false, false, "", 14, 54, 30)
	_enemy(h, "gy_ne_2", "Grave Stalker", "skeleton_rogue", "courtyard", c + Vector3(22.5, 1.0, -11.0), 105, 38.0, 14.0, false, false, false, false, "", 14, 50, 28)
	_enemy(h, "gy_ne_3", "Cultist Archer", "skeleton_rogue", "courtyard", c + Vector3(25.0, 1.0, -15.5), 100, 30.0, 10.0, false, false, false, true, "", 14, 55, 30)
	_cracked_wall(h, "gy_cracked_orchard", c + Vector3(29.5, 0, -12.0), 90.0)
	_chest(h, "gy_secret_chest", c + Vector3(33.2, 0, -12.0), true, -90.0)
	_secret(h, "courtyard", c + Vector3(33.2, 0, -12.0))

	# Scattered Gravestones, Dead Trees, Coffins & Motes
	for gp in [
		Vector3(-12, 0, -4), Vector3(-16, 0, 2), Vector3(11, 0, -3), Vector3(14, 0, 4),
		Vector3(-10, 0, 20), Vector3(12, 0, 22), Vector3(-28, 0, 2), Vector3(27, 0, 2),
	]:
		h._place(H_PATH + "gravestone.gltf", c + gp, randf_range(-14, 14), 1.15)
		h._place(H_PATH + "grave_A.gltf", c + gp + Vector3(0, 0, 1.3), 0.0, 1.0)
	for tp in [Vector3(-32, 0, -24), Vector3(32, 0, -24), Vector3(-32, 0, 24), Vector3(32, 0, 24), Vector3(-9, 0, -20), Vector3(10, 0, -20)]:
		h._place(H_PATH + "tree_dead_large_decorated.gltf", c + tp, randf_range(0, 360), 1.3)
	_zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 30.0, Color(0.86, 0.96, 0.56), 42))

	# Locked Gate to Abandoned Crypt (requires Iron Chapel Key!) — FLANKED BY SOLID WALLS!
	_solid_fence(h, c + Vector3(-20.0, 0, -22.5), Vector3(36.0, 3.4, 0.8), 0.0)
	_solid_fence(h, c + Vector3(20.0, 0, -22.5), Vector3(36.0, 3.4, 0.8), 0.0)
	h._place(H_PATH + "crypt.gltf", c + Vector3(0, 0, -28.0), 0.0, 1.3)
	_gate(h, "crypt_gate", "chapel_key", 0, "Abandoned Crypt Gate", c + Vector3(0, 0, -22.5), 0.0)
	_prop(h, c + Vector3(0, 1.0, -21.0), "gate_crypt_gate", "[E] Unlock Crypt Gate (Chapel Key)")
	h._make_portal(c + Vector3(0, 1.5, 27.2), "sanctuary", "[E] Ashen Village", Color(1.0, 0.72, 0.28), "courtyard")
	h._make_portal(c + Vector3(0, 1.5, -26.2), "nave", "[E] Abandoned Crypt", Color(0.68, 0.38, 1.0), "courtyard")


# ==================== ZONE 2: ABANDONED CRYPT (84x66 — 7 AREAS, 3 SECRETS, TWIN BRAZIERS!) ====================
static func _build_crypt(h: Node3D) -> void:
	var c := Vector3(280, 0, 0)
	_skirt(h, c, Color(0.05, 0.04, 0.08), 240.0)
	_floor(h, c + Vector3(0, -0.5, 0), Vector3(84, 1.0, 66), TexFactory.get_material("crypt_stone", Vector3(16, 13, 1)))
	_bounds(h, c, 82.0, 64.0)

	# Grand perimeter dungeon walls
	_wall_line(h, c + Vector3(-36, 0, -31.5), Vector3(1, 0, 0), 19, 0.0)
	_wall_line(h, c + Vector3(-40.5, 0, -26), Vector3(0, 0, 1), 14, 90.0)
	h._place(D_PATH + "wall_doorway.glb", c + Vector3(0, 0, -31.2), 0.0, 1.25)

	# Nave Pillars
	for px in [-10.0, 10.0]:
		for pz in [-16.0, -6.0, 4.0, 14.0]:
			h._place(D_PATH + "pillar_decorated.gltf.glb", c + Vector3(px, 0, pz), 0.0, 1.18)

	# Entry Vestibule + Healing Shrine
	h._place(H_PATH + "shrine.gltf", c + Vector3(-6.0, 0, 22.0), 30.0, 1.15)
	_prop(h, c + Vector3(-5.5, 1.0, 22.0), "shrine", "[E] Healing Shrine")
	_enemy(h, "cr_ent_1", "Crypt Acolyte", "skeleton", "nave", c + Vector3(3.0, 1.0, 16.0), 130, 48.0, 22.0, false, false, false, false, "", 15, 58, 32)
	_enemy(h, "cr_ent_2", "Mourning Wraith", "wraith", "nave", c + Vector3(-3.0, 1.0, 11.0), 135, 50.0, 15.0, true, false, false, false, "", 16, 68, 38)

	# Great Nave Hall + Spike Traps + Explosive Casks
	_spike_trap(h, c + Vector3(-4.5, 0, 0.0))
	_spike_trap(h, c + Vector3(4.5, 0, 0.0))
	_spike_trap(h, c + Vector3(0.0, 0, -11.0))
	_cask(h, c + Vector3(0.0, 0, 3.5))
	_enemy(h, "cr_nave_1", "Crypt Banshee", "wraith", "nave", c + Vector3(5.5, 1.0, -4.5), 140, 50.0, 15.0, true, false, false, true, "", 17, 74, 42)
	_enemy(h, "cr_nave_2", "Bone Guard", "skeleton", "nave", c + Vector3(-5.0, 1.0, -7.0), 135, 50.0, 25.0, false, false, false, false, "", 16, 62, 34)
	h._make_lantern_light(c + Vector3(0, 2.2, 0), Color(0.68, 0.36, 1.0), 3.2, 18.0, true)

	# ---- WEST WING: LIBRARY + SLIDING BOOKCASE (SECRET #1) + BRAZIER #1 ----
	h._place(D_PATH + "table_long_tablecloth_decorated_A.gltf.glb", c + Vector3(-26, 0, 0), 90.0, 1.15)
	h._place(D_PATH + "shelf_large.gltf.glb", c + Vector3(-28, 0, -12), 0.0, 1.2)
	_brazier(h, "crypt_brazier_west", c + Vector3(-28, 0, -4.0), "[E] Light West Seal Brazier")
	_prop(h, c + Vector3(-24, 1.0, 4.5), "lore_lore_03_vaelor", "[E] Read: Sealed Note M.V.")
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(-24, 0, 4.5), 90.0, 1.15)
	_enemy(h, "cr_lib_1", "Mourning Wraith", "wraith", "nave", c + Vector3(-23, 1.0, -2.0), 140, 50.0, 15.0, true, false, false, true, "", 16, 70, 40)
	_enemy(h, "cr_lib_2", "Crypt Skeleton", "skeleton", "nave", c + Vector3(-26, 1.0, 9.0), 130, 48.0, 22.0, false, false, false, false, "", 15, 58, 32)
	h._sliding_wall = h._place(D_PATH + "wall_shelves.gltf.glb", c + Vector3(-34.5, 0, -8.0), 90.0, 1.25)
	_chest(h, "cr_lib_chest", c + Vector3(-38.0, 0, -8.0), true, 90.0)
	_prop(h, c + Vector3(-32.2, 1.0, -2.0), "secret_lever", "[E] Pull Library Lever", true)
	_secret(h, "nave", c + Vector3(-32.2, 0, -2.0))

	# ---- EAST WING: FLOODED OSSUARY + OSSUARY LICH MINI-BOSS + BRAZIER #2 + CRACKED WALL SECRET ----
	_spike_trap(h, c + Vector3(22.0, 0, 4.0))
	_brazier(h, "crypt_brazier_east", c + Vector3(28.0, 0, -4.0), "[E] Light East Seal Brazier")
	_enemy(h, "cr_miniboss_lich", "Ossuary Lich-Acolyte", "wraith", "nave", c + Vector3(26.0, 1.2, -10.5), 250, 68.0, 20.0, true, false, true, true, "", 19, 140, 110)
	_enemy(h, "cr_east_1", "Bone Guard", "skeleton", "nave", c + Vector3(22.0, 1.0, -6.0), 140, 50.0, 26.0, false, false, false, false, "", 16, 62, 34)
	_enemy(h, "cr_east_2", "Crypt Archer", "skeleton_rogue", "nave", c + Vector3(27.0, 1.0, 9.0), 105, 32.0, 12.0, false, false, false, true, "", 15, 58, 32)
	_cracked_wall(h, "cr_cracked_ossuary", c + Vector3(34.0, 0, 0.0), 90.0)
	_chest(h, "cr_oss_secret_chest", c + Vector3(37.5, 0, 0.0), true, -90.0)
	_secret(h, "nave", c + Vector3(37.5, 0, 0.0))
	h._place(H_PATH + "plaque_candles.gltf", c + Vector3(22.0, 0, -16.0), 0.0, 1.15)
	_prop(h, c + Vector3(22.0, 1.0, -16.0), "lore_lore_04_warden", "[E] Read: Warden's Oath")
	_chest(h, "cr_east_chest", c + Vector3(29.0, 0, -18.0), false, 180.0)
	_secret(h, "nave", c + Vector3(29.0, 0, -18.0))
	_zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 34.0, Color(0.68, 0.38, 1.0), 46))

	# Twin Brazier Seal Gate to Warden's Sanctum — FLANKED BY SOLID DUNGEON WALLS!
	_solid_stone_barrier(h, c + Vector3(-22.0, 0, -24.5), Vector3(40.0, 3.8, 0.9))
	_solid_stone_barrier(h, c + Vector3(22.0, 0, -24.5), Vector3(40.0, 3.8, 0.9))
	_gate(h, "sanctum_seal_gate", "", 2, "Twin Brazier Seal", c + Vector3(0, 0, -24.5), 0.0)
	_prop(h, c + Vector3(0, 1.0, -22.5), "gate_sanctum_seal_gate", "[E] Seal Door (Light 2 Braziers)")
	h._make_portal(c + Vector3(0, 1.5, 29.0), "courtyard", "[E] Old Graveyard", Color(0.35, 0.80, 1.0), "nave")
	h._make_portal(c + Vector3(0, 1.5, -29.2), "sanctum", "[E] Warden's Sanctum", Color(1.0, 0.24, 0.30), "nave")


# ==================== ZONE 3: WARDEN'S SANCTUM (40x40 — 3-PHASE BOSS CATHEDRAL) ====================
static func _build_sanctum(h: Node3D) -> void:
	var c := Vector3(440, 0, 0)
	_skirt(h, c, Color(0.06, 0.03, 0.05), 180.0)
	_floor(h, c + Vector3(0, -0.5, 0), Vector3(40, 1.0, 40), TexFactory.get_material("sanctum_stone", Vector3(9, 9, 1)))
	_bounds(h, c, 38.0, 38.0)

	_wall_line(h, c + Vector3(-16, 0, -18.2), Vector3(1, 0, 0), 9, 0.0)
	_wall_line(h, c + Vector3(-18.5, 0, -14), Vector3(0, 0, 1), 8, 90.0)
	_wall_line(h, c + Vector3(18.5, 0, -14), Vector3(0, 0, 1), 8, -90.0)

	for i in range(6):
		var a := float(i) * TAU / 6.0 + 0.52
		h._place(D_PATH + "pillar_decorated.gltf.glb", c + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0), 0.0, 1.35)
	for bp in [Vector3(-10, 0, -10), Vector3(10, 0, -10), Vector3(-10, 0, 9), Vector3(10, 0, 9)]:
		h._place(D_PATH + "torch_lit.gltf.glb", c + bp, 0.0, 1.35)
		h._make_lantern_light(c + bp + Vector3(0, 1.8, 0), Color(1.0, 0.26, 0.18), 3.8, 18.0, true)
	h._place(H_PATH + "skull_candle.gltf", c + Vector3(-4.5, 0, -14.5), 10.0, 1.6)
	h._place(H_PATH + "skull_candle.gltf", c + Vector3(4.5, 0, -14.5), -10.0, 1.6)
	_cask(h, c + Vector3(-7.0, 0, 0.0))
	_cask(h, c + Vector3(7.0, 0, 0.0))
	_zr(h).add_child(FXFactoryScript.make_ambient_motes(c + Vector3(0, 1.8, 0), 16.0, Color(1.0, 0.34, 0.22), 36))

	var bspot := OmniLight3D.new()
	bspot.position = c + Vector3(0, 7.5, -3.0)
	bspot.light_color = Color(1.0, 0.72, 0.65)
	bspot.light_energy = 3.5
	bspot.omni_range = 24.0
	_zr(h).add_child(bspot)

	h._active_boss = _enemy(h, "ch1_boss_warden", "The Crypt Warden", "boss_warden", "sanctum", c + Vector3(0, 1.5, -4.0), 680, 105.0, 35.0, false, true, false, false, "", 24, 340, 260)
	h._make_portal(c + Vector3(0, 1.5, 16.5), "sanctuary", "[E] Ashen Village", Color(1.0, 0.72, 0.28), "sanctum")


# ==================== HELPERS ====================

static func _skirt(h: Node3D, pos: Vector3, col: Color, sz: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	_floor(h, pos + Vector3(0, -0.58, 0), Vector3(sz, 0.2, sz), mat)


static func _floor(h: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	_zr(h).add_child(body)


static func _solid_fence(h: Node3D, pos: Vector3, sz: Vector3, yaw_deg: float) -> void:
	var b := StaticBody3D.new()
	b.position = pos + Vector3(0, sz.y * 0.5, 0)
	b.rotation_degrees.y = yaw_deg
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	b.add_child(cs)
	var span := maxf(sz.x, sz.z)
	var count := maxi(1, int(round(span / 4.2)))
	var step := span / float(count)
	var is_x := (sz.x >= sz.z)
	for i in range(count):
		var offset := -span * 0.5 + step * (float(i) + 0.5)
		var fpos := Vector3(offset, -sz.y * 0.5, 0) if is_x else Vector3(0, -sz.y * 0.5, offset)
		var fence_path := H_PATH + "fence.gltf"
		if not h._model_cache.has(fence_path) and ResourceLoader.exists(fence_path):
			h._model_cache[fence_path] = load(fence_path)
		var f: Node3D
		if h._model_cache.has(fence_path):
			f = (h._model_cache[fence_path] as PackedScene).instantiate()
		else:
			f = Node3D.new()
		f.position = fpos
		f.rotation_degrees.y = 0.0 if is_x else 90.0
		f.scale = Vector3(1.15, 1.25, 1.15)
		b.add_child(f)
	_zr(h).add_child(b)


static func _solid_stone_barrier(h: Node3D, pos: Vector3, sz: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = pos + Vector3(0, sz.y * 0.5, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = TexFactory.get_material("crypt_stone", Vector3(maxf(1.0, sz.x / 4.0), 1.0, 1.0))
	b.add_child(mi)
	b.add_to_group("occluder")
	_zr(h).add_child(b)


static func _build_well_visual(h: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	var rim := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.05
	cm.bottom_radius = 1.12
	cm.height = 0.95
	rim.mesh = cm
	rim.position = Vector3(0, 0.48, 0)
	rim.material_override = TexFactory.get_material("cobble", Vector3(2, 1, 1))
	root.add_child(rim)
	var water := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.80
	wm.bottom_radius = 0.80
	wm.height = 0.1
	water.mesh = wm
	water.position = Vector3(0, 0.94, 0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.18, 0.62, 0.95, 0.92)
	wmat.emission_enabled = true
	wmat.emission = Color(0.18, 0.58, 0.92)
	wmat.emission_energy_multiplier = 0.85
	wmat.roughness = 0.15
	water.material_override = wmat
	root.add_child(water)
	for sx in [-0.92, 0.92]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.16, 2.0, 0.16)
		post.mesh = pm
		post.position = Vector3(sx, 1.4, 0)
		post.material_override = TexFactory.get_material("wood", Vector3(1, 2, 1))
		root.add_child(post)
	var roof := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(2.3, 0.25, 1.3)
	roof.mesh = rbm
	roof.position = Vector3(0, 2.45, 0)
	roof.material_override = TexFactory.get_material("wood", Vector3(2, 1, 1))
	root.add_child(roof)
	_zr(h).add_child(root)


static func _bounds(h: Node3D, center: Vector3, w: float, d: float) -> void:
	for pair in [
		[Vector3(0, 1.5, -d * 0.5), Vector3(w, 3.0, 0.8)],
		[Vector3(0, 1.5, d * 0.5), Vector3(w, 3.0, 0.8)],
		[Vector3(-w * 0.5, 1.5, 0), Vector3(0.8, 3.0, d)],
		[Vector3(w * 0.5, 1.5, 0), Vector3(0.8, 3.0, d)],
	]:
		var b := StaticBody3D.new()
		b.position = center + pair[0]
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = pair[1]
		cs.shape = bs
		b.add_child(cs)
		_zr(h).add_child(b)


static func _wall_line(h: Node3D, start: Vector3, dir: Vector3, count: int, yaw: float) -> void:
	for i in range(count):
		var p := start + dir * (float(i) * 4.0)
		var m := "wall_archedwindow_gated.gltf.glb" if (i % 3 == 1) else "wall.gltf.glb"
		h._place(D_PATH + m, p, yaw, 1.0)
		if i % 3 == 0:
			h._place(D_PATH + "banner_patternA_red.gltf.glb", p + Vector3(0, 0.1, 0), yaw, 1.0)


static func _npc(h: Node3D, pos: Vector3, rig_k: String, yaw: float) -> void:
	var rig := EnemyRigScript.new()
	rig.kind = rig_k
	rig.position = pos
	rig.rotation.y = yaw
	_zr(h).add_child(rig)


static func _prop(h: Node3D, pos: Vector3, itype: String, prompt: String, one_shot: bool = false) -> void:
	var prop := Area3D.new()
	prop.set_script(InteractableScript)
	prop.interact_type = itype
	prop.prompt_text = prompt
	prop.one_shot = one_shot
	prop.position = pos
	prop.add_to_group("interactables")
	_zr(h).add_child(prop)


static func _crate(h: Node3D, pos: Vector3, is_urn: bool) -> void:
	var b := StaticBody3D.new()
	b.set_script(BreakableScript)
	b.is_urn = is_urn
	b.position = pos
	_zr(h).add_child(b)


static func _cask(h: Node3D, pos: Vector3) -> void:
	var c := StaticBody3D.new()
	c.set_script(ExplosiveCaskScript)
	c.position = pos
	_zr(h).add_child(c)


static func _spike_trap(h: Node3D, pos: Vector3) -> void:
	var t := Area3D.new()
	t.set_script(SpikeTrapScript)
	t.position = pos
	t.add_to_group("spike_traps")
	_zr(h).add_child(t)


static func _cracked_wall(h: Node3D, wid: String, pos: Vector3, yaw: float) -> void:
	var w := StaticBody3D.new()
	w.set_script(CrackedWallScript)
	w.position = pos
	w.setup(wid, yaw)
	w.add_to_group("cracked_walls")
	_zr(h).add_child(w)


static func _chest(h: Node3D, cid: String, pos: Vector3, is_gold: bool, yaw: float) -> void:
	var ch := Area3D.new()
	ch.set_script(TreasureChestScript)
	ch.position = pos
	ch.setup(cid, is_gold, yaw)
	ch.add_to_group("chests")
	_zr(h).add_child(ch)


static func _brazier(h: Node3D, bid: String, pos: Vector3, label_txt: String) -> void:
	var b := Area3D.new()
	b.set_script(BrazierScript)
	b.position = pos
	b.setup(bid, label_txt)
	b.add_to_group("braziers")
	_zr(h).add_child(b)


static func _gate(h: Node3D, gid: String, req_key: String, req_braziers: int, dname: String, pos: Vector3, yaw: float) -> StaticBody3D:
	var g := StaticBody3D.new()
	g.set_script(LockedGateScript)
	g.position = pos
	g.rotation_degrees.y = yaw
	g.setup(gid, req_key, req_braziers, dname)
	g.add_to_group("locked_gates")
	_zr(h).add_child(g)
	return g


static func _secret(h: Node3D, zone_id: String, pos: Vector3) -> void:
	if not h._secret_positions.has(zone_id):
		h._secret_positions[zone_id] = []
	h._secret_positions[zone_id].append(pos)


static func _enemy(
	h: Node3D, uid: String, ename: String, rkind: String, zone: String, pos: Vector3,
	hp: int, stag: float, arm: float, spectral: bool, boss: bool, miniboss: bool,
	ranged: bool, drop_key: String, dmg: int, xp_r: int, gold_r: int
) -> Node3D:
	var enemy := CharacterBody3D.new()
	enemy.set_script(EnemyAIScript)
	enemy.enemy_uid = uid
	enemy.enemy_name = ename
	enemy.rig_kind = rkind
	enemy.zone_id = zone
	enemy.max_hp = hp
	enemy.max_stagger = stag
	enemy.armor = arm
	enemy.is_spectral = spectral
	enemy.is_boss = boss
	enemy.is_miniboss = miniboss
	enemy.is_ranged = ranged
	enemy.drops_key = drop_key
	enemy.attack_damage = dmg
	enemy.attack_range = 3.6 if boss else (9.5 if ranged else 2.2)
	enemy.xp_reward = xp_r
	enemy.gold_reward = gold_r
	enemy.position = pos
	enemy.add_to_group("enemies")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.9 if boss else 0.5
	cap.height = 2.0 if boss else 1.1
	col.shape = cap
	enemy.add_child(col)
	_zr(h).add_child(enemy)
	return enemy
