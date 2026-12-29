class_name HeroRig
extends Node3D

## Commercial-grade rigged & animated 3D hero using CC0 KayKit Adventurers GLB models:
##   - "vanguard"     : Knight.glb (plate armor, greathelm, sword & kite shield)
##   - "nightstalker" : Rogue_Hooded.glb (hooded cloak, agile assassin gear)
##   - "voidweaver"   : Mage.glb (pointed wizard robes, arcane staff)
## Smooth crossfading across 76+ skeletal animations + glowing Ethereal weapon swap aura!

const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")

const MODEL_PATHS: Dictionary = {
	"vanguard": "res://assets/models/kaykit/characters/Knight.glb",
	"nightstalker": "res://assets/models/kaykit/characters/Rogue_Hooded.glb",
	"voidweaver": "res://assets/models/kaykit/characters/Mage.glb",
}

var archetype: String = "vanguard"
var weapon_visual: String = "physical"

var _model_root: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _eth_blade: Node3D
var _aura_ring: MeshInstance3D
var _action_timer: float = 0.0
var _current_anim: String = ""
var _move_ratio: float = 0.0
var _is_dead: bool = false


func _ready() -> void:
	build_archetype(archetype)


func build_archetype(arch: String) -> void:
	archetype = arch
	for c in get_children():
		c.queue_free()
	_eth_blade = null
	_anim = null
	_skeleton = null
	_current_anim = ""

	var path: String = MODEL_PATHS.get(arch, MODEL_PATHS["vanguard"])
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		_model_root = packed.instantiate()
		_model_root.scale = Vector3(1.12, 1.12, 1.12)
		add_child(_model_root)
		_anim = _model_root.find_child("AnimationPlayer", true, false)
		_skeleton = _model_root.find_child("Skeleton3D", true, false)
		_clean_extra_gear(_model_root)
		_setup_ethereal_weapon_attachment()
		_play_clip("Idle", 0.0, true)

	# Sleek Diablo/Hades-style ground selection ring for crisp readability
	var ring_col := Color(0.95, 0.78, 0.30, 0.52)
	if arch == "nightstalker": ring_col = Color(0.32, 0.88, 0.96, 0.52)
	elif arch == "voidweaver": ring_col = Color(0.76, 0.38, 1.0, 0.58)
	_aura_ring = FXFactoryScript.make_ground_ring(0.76, ring_col)
	add_child(_aura_ring)
	set_weapon_visual(weapon_visual)


func _clean_extra_gear(root: Node) -> void:
	# KayKit ships alternate swords & shields visible together by default!
	var hide_names := ["2H_Sword", "1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Round_Shield"]
	for n in root.find_children("*", "Node3D", true, false):
		if n.name in hide_names:
			n.visible = false


func _setup_ethereal_weapon_attachment() -> void:
	if _skeleton == null:
		return
	var bone_idx := _skeleton.find_bone("handslot.r")
	if bone_idx < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.bone_idx = bone_idx
	_skeleton.add_child(ba)

	_eth_blade = Node3D.new()
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 1.32, 0.14)
	blade.mesh = bm
	blade.position = Vector3(0, 0.75, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.74, 0.40, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.68, 0.28, 1.0)
	mat.emission_energy_multiplier = 3.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blade.material_override = mat
	_eth_blade.add_child(blade)
	_eth_blade.visible = false
	ba.add_child(_eth_blade)


func set_weapon_visual(dmg_type: String) -> void:
	weapon_visual = dmg_type
	var is_eth := (dmg_type == "ethereal")
	if _eth_blade:
		_eth_blade.visible = is_eth
	if _model_root:
		var steel_sword := _model_root.find_child("1H_Sword", true, false)
		if steel_sword is Node3D:
			steel_sword.visible = not is_eth
	if _aura_ring and _aura_ring.material_override is StandardMaterial3D:
		var m: StandardMaterial3D = _aura_ring.material_override
		var col := Color(0.74, 0.36, 1.0, 0.72) if is_eth else Color(0.95, 0.78, 0.30, 0.52)
		m.albedo_color = col
		m.emission = col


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
	tw.tween_property(_model_root, "scale", Vector3(1.22, 1.04, 1.22), 0.06)
	tw.tween_property(_model_root, "scale", Vector3(1.12, 1.12, 1.12), 0.10)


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
	if _anim == null:
		return
	if not _anim.has_animation(clip):
		return
	if _current_anim == clip and _anim.is_playing() and loop:
		return
	var res := _anim.get_animation(clip)
	if res:
		res.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_anim.speed_scale = speed
	_anim.play(clip, blend)
	_current_anim = clip
