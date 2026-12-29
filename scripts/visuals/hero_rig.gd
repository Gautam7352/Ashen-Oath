class_name HeroRig
extends Node3D

## Commercial-grade rigged & animated 3D hero using CC0 KayKit Adventurers GLB models
## + all verified CC0 KayKit weapons/offhands (ZERO primitive BoxMesh swords!).
## Features Fresnel rim light, Ethereal/Psychic emissive weapon glow, grounded contact
## shadow decal, Hades-style white hit-flash pulse, and dash afterimage ghosts.

const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const WEAPON_DIR := "res://assets/models/kaykit/weapons/"
const RIM_SHADER := "res://assets/shaders/rim_light.gdshader"
const FLASH_SHADER := "res://assets/shaders/hit_flash.gdshader"

const MODEL_PATHS: Dictionary = {
	"vanguard": "res://assets/models/kaykit/characters/Knight.glb",
	"nightstalker": "res://assets/models/kaykit/characters/Rogue_Hooded.glb",
	"voidweaver": "res://assets/models/kaykit/characters/Mage.glb",
}

const DEFAULT_BUILTIN_HIDE := [
	"2H_Sword", "1H_Sword", "1H_Sword_Offhand",
	"Badge_Shield", "Rectangle_Shield", "Round_Shield",
	"Spellbook", "Spellbook_open", "Knife", "Knife_Offhand",
	"Crossbow", "1H_Wand", "2H_Staff", "Mug",
]

var archetype: String = "vanguard"
var weapon_visual: String = "physical"
var weapon_model_key: String = "sword_1handed"
var offhand_model_key: String = "shield_badge_color"

var _model_root: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _mainhand_ba: BoneAttachment3D
var _offhand_ba: BoneAttachment3D
var _equipped_weapon_node: Node3D
var _equipped_offhand_node: Node3D
var _aura_ring: MeshInstance3D
var _flash_mat: ShaderMaterial
var _action_timer: float = 0.0
var _current_anim: String = ""
var _move_ratio: float = 0.0
var _is_dead: bool = false


func _ready() -> void:
	build_archetype(archetype)


static func clean_extra_gear(root: Node, hide_all_weapons: bool = false) -> void:
	var hide_names := ["2H_Sword", "1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Round_Shield"]
	if hide_all_weapons:
		hide_names = DEFAULT_BUILTIN_HIDE
	for n in root.find_children("*", "Node3D", true, false):
		if n.name in hide_names:
			n.visible = false


func build_archetype(arch: String) -> void:
	archetype = arch
	for c in get_children():
		c.queue_free()
	_anim = null
	_skeleton = null
	_mainhand_ba = null
	_offhand_ba = null
	_equipped_weapon_node = null
	_equipped_offhand_node = null
	_current_anim = ""
	_is_dead = false

	var path: String = MODEL_PATHS.get(arch, MODEL_PATHS["vanguard"])
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		_model_root = packed.instantiate()
		_model_root.scale = Vector3(1.12, 1.12, 1.12)
		add_child(_model_root)
		_anim = _model_root.find_child("AnimationPlayer", true, false)
		_skeleton = _model_root.find_child("Skeleton3D", true, false)
		clean_extra_gear(_model_root, true)
		_setup_bone_attachments()
		_setup_overlays(_model_root, arch)
		_play_clip("Idle", 0.0, true)

	# Grounded soft contact shadow decal for crisp isometric depth
	_add_contact_shadow()

	# Sleek Diablo/Hades-style ground selection ring
	var ring_col := Color(0.95, 0.78, 0.30, 0.52)
	if arch == "nightstalker": ring_col = Color(0.32, 0.88, 0.96, 0.52)
	elif arch == "voidweaver": ring_col = Color(0.76, 0.38, 1.0, 0.58)
	_aura_ring = FXFactoryScript.make_ground_ring(0.76, ring_col)
	add_child(_aura_ring)
	set_equipment_visuals(weapon_model_key, weapon_visual, offhand_model_key)


func _add_contact_shadow() -> void:
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.62
	cm.bottom_radius = 0.62
	cm.height = 0.015
	cm.radial_segments = 20
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.02, 0.02, 0.05, 0.42)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position = Vector3(0, 0.02, 0)
	add_child(sh)


func _setup_overlays(root: Node, arch: String) -> void:
	var rim_col := Color(0.98, 0.82, 0.38, 0.48)
	if arch == "nightstalker": rim_col = Color(0.35, 0.88, 1.0, 0.50)
	elif arch == "voidweaver": rim_col = Color(0.78, 0.42, 1.0, 0.55)
	if ResourceLoader.exists(RIM_SHADER):
		var rim := ShaderMaterial.new()
		rim.shader = load(RIM_SHADER)
		rim.set_shader_parameter("rim_color", rim_col)
		rim.set_shader_parameter("intensity", 0.68)
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = rim
	if ResourceLoader.exists(FLASH_SHADER):
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = load(FLASH_SHADER)
		_flash_mat.set_shader_parameter("flash_amount", 0.0)


func _setup_bone_attachments() -> void:
	if _skeleton == null:
		return
	var r_idx := _skeleton.find_bone("handslot.r")
	if r_idx >= 0:
		_mainhand_ba = BoneAttachment3D.new()
		_mainhand_ba.bone_idx = r_idx
		_skeleton.add_child(_mainhand_ba)
	var l_idx := _skeleton.find_bone("handslot.l")
	if l_idx >= 0:
		_offhand_ba = BoneAttachment3D.new()
		_offhand_ba.bone_idx = l_idx
		_skeleton.add_child(_offhand_ba)


func set_equipment_visuals(model_key: String, dmg_type: String, offhand_key: String = "") -> void:
	weapon_model_key = model_key if model_key != "" else "sword_1handed"
	weapon_visual = dmg_type
	offhand_model_key = offhand_key

	if _mainhand_ba:
		if _equipped_weapon_node:
			_equipped_weapon_node.queue_free()
			_equipped_weapon_node = null
		var wpath := "%s%s.gltf" % [WEAPON_DIR, weapon_model_key]
		if not ResourceLoader.exists(wpath):
			wpath = "%ssword_1handed.gltf" % WEAPON_DIR
		if ResourceLoader.exists(wpath):
			_equipped_weapon_node = load(wpath).instantiate()
			if weapon_model_key in ["crossbow_1handed", "crossbow_2handed"]:
				_equipped_weapon_node.rotation_degrees = Vector3(0, 90, 0)
			_apply_weapon_element_glow(_equipped_weapon_node, dmg_type)
			_mainhand_ba.add_child(_equipped_weapon_node)

	if _offhand_ba:
		if _equipped_offhand_node:
			_equipped_offhand_node.queue_free()
			_equipped_offhand_node = null
		var is_2h := weapon_model_key in ["sword_2handed", "sword_2handed_color", "axe_2handed", "crossbow_2handed", "staff"]
		if not is_2h and offhand_model_key != "":
			var opath := "%s%s.gltf" % [WEAPON_DIR, offhand_model_key]
			if ResourceLoader.exists(opath):
				_equipped_offhand_node = load(opath).instantiate()
				_offhand_ba.add_child(_equipped_offhand_node)

	if _aura_ring and _aura_ring.material_override is StandardMaterial3D:
		var m: StandardMaterial3D = _aura_ring.material_override
		var col := Color(0.95, 0.78, 0.30, 0.52)
		if dmg_type == "ethereal": col = Color(0.74, 0.36, 1.0, 0.72)
		elif dmg_type == "psychic": col = Color(1.0, 0.36, 0.80, 0.72)
		m.albedo_color = col
		m.emission = col


func _apply_weapon_element_glow(node: Node, dmg_type: String) -> void:
	if dmg_type == "physical":
		return
	var col := Color(0.72, 0.35, 1.0) if dmg_type == "ethereal" else Color(1.0, 0.32, 0.82)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = col.lightened(0.20)
	glow_mat.emission_enabled = true
	glow_mat.emission = col
	glow_mat.emission_energy_multiplier = 1.65
	glow_mat.roughness = 0.25
	glow_mat.metallic = 0.35
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = glow_mat


func set_weapon_visual(dmg_type: String) -> void:
	set_equipment_visuals(weapon_model_key, dmg_type, offhand_model_key)


func set_move_ratio(r: float) -> void:
	_move_ratio = clampf(r, 0.0, 1.0)


func play_action(state: String, duration: float = 0.32) -> void:
	_action_timer = maxf(0.18, duration)
	match state:
		"combo_1": _play_clip("1H_Melee_Attack_Slice_Diagonal", 0.06, false, 1.35)
		"combo_2": _play_clip("1H_Melee_Attack_Slice_Horizontal", 0.06, false, 1.40)
		"combo_3": _play_clip("1H_Melee_Attack_Chop", 0.06, false, 1.25)
		"charge": _play_clip("2H_Melee_Idle", 0.08, true, 1.0)
		"spin_cleave": _play_clip("2H_Melee_Attack_Spin", 0.05, false, 1.35)
		"dodge": _play_clip("Dodge_Forward", 0.05, false, 1.65)
		"skill": _play_clip("Spellcast_Raise", 0.08, false, 1.35)
		"takedown": _play_clip("2H_Melee_Attack_Chop", 0.04, false, 1.20)
		"cheer": _play_clip("Cheer", 0.12, false, 1.0)
		"death":
			_is_dead = true
			_play_clip("Death_A", 0.10, false, 1.0)
		_:
			_play_clip("1H_Melee_Attack_Slice_Diagonal", 0.06, false, 1.2)


func flash_hit() -> void:
	if _model_root == null:
		return
	var tw := create_tween()
	tw.tween_property(_model_root, "scale", Vector3(1.22, 1.04, 1.22), 0.05)
	tw.tween_property(_model_root, "scale", Vector3(1.12, 1.12, 1.12), 0.09)
	if _flash_mat:
		_flash_mat.set_shader_parameter("flash_amount", 0.90)
		for mi in _model_root.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _flash_mat
		var ftw := create_tween()
		ftw.tween_method(func(v: float) -> void:
			if _flash_mat:
				_flash_mat.set_shader_parameter("flash_amount", v)
		, 0.90, 0.0, 0.10)


func spawn_afterimage(parent_world: Node) -> void:
	if parent_world == null:
		return
	var ghost := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.36
	cap.height = 1.45
	ghost.mesh = cap
	var mat := StandardMaterial3D.new()
	var col := Color(0.55, 0.85, 1.0, 0.38) if weapon_visual == "physical" else Color(0.75, 0.38, 1.0, 0.42)
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost.material_override = mat
	parent_world.add_child(ghost)
	ghost.global_position = global_position + Vector3(0, 0.85, 0)
	var tw := ghost.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


func _process(delta: float) -> void:
	if _is_dead or _anim == null:
		return
	if _action_timer > 0.0:
		_action_timer -= delta
		return
	if _move_ratio > 0.1:
		_play_clip("Running_A", 0.14, true, 1.15)
	else:
		_play_clip("Idle", 0.18, true, 1.0)


func _play_clip(clip: String, blend: float, loop: bool, speed: float = 1.0) -> void:
	if _anim == null or not _anim.has_animation(clip):
		return
	if _current_anim == clip and _anim.is_playing() and loop:
		return
	var res := _anim.get_animation(clip)
	if res:
		res.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_anim.speed_scale = speed
	_anim.play(clip, blend)
	_current_anim = clip
