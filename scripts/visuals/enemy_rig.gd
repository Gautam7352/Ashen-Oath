class_name EnemyRig
extends Node3D

## Commercial-grade rigged & animated 3D enemies, 5 uniquely silhouetted Bosses & Hub NPCs
## using CC0 KayKit GLB/GLTF models + distinct weapon/dungeon/halloween attachments!
## Features grounded contact shadows, Hades white hit-flash, frost chill tint & rim lighting.

const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const WPN_DIR := "res://assets/models/kaykit/weapons/"
const HALLOWEEN_DIR := "res://assets/models/kaykit/halloween/"
const DUNGEON_DIR := "res://assets/models/kaykit/dungeon/"
const FLASH_SHADER := "res://assets/shaders/hit_flash.gdshader"

const MODEL_PATHS: Dictionary = {
	"skeleton": "res://assets/models/kaykit/skeletons/Skeleton_Warrior.glb",
	"skeleton_rogue": "res://assets/models/kaykit/skeletons/Skeleton_Rogue.glb",
	"wraith": "res://assets/models/kaykit/skeletons/Skeleton_Mage.glb",
	"boss_warden": "res://assets/models/kaykit/skeletons/Skeleton_Warrior.glb",
	"boss_matriarch": "res://assets/models/kaykit/skeletons/Skeleton_Mage.glb",
	"boss_corsair": "res://assets/models/kaykit/skeletons/Skeleton_Rogue.glb",
	"boss_vaelor": "res://assets/models/kaykit/skeletons/Skeleton_Mage.glb",
	"boss_sovereign": "res://assets/models/kaykit/skeletons/Skeleton_Warrior.glb",
	"npc_smith": "res://assets/models/kaykit/characters/Barbarian.glb",
	"npc_mystic": "res://assets/models/kaykit/characters/Mage.glb",
	"npc_pip": "res://assets/models/kaykit/characters/Rogue.glb",
	"npc_tomas": "res://assets/models/kaykit/characters/Knight.glb",
}

const BOSS_STYLES: Dictionary = {
	"boss_warden": {"scale": 1.85, "tint": Color(1.15, 0.85, 0.88), "emit": Color(0.55, 0.06, 0.08), "ring": Color(1.0, 0.16, 0.22, 0.65), "fire_a": Color(1.0, 0.25, 0.18), "fire_b": Color(0.55, 0.02, 0.08)},
	"boss_matriarch": {"scale": 1.92, "tint": Color(0.75, 1.25, 0.82), "emit": Color(0.08, 0.52, 0.18), "ring": Color(0.28, 0.96, 0.45, 0.68), "fire_a": Color(0.32, 0.98, 0.42), "fire_b": Color(0.06, 0.40, 0.12)},
	"boss_corsair": {"scale": 1.86, "tint": Color(0.72, 1.05, 1.25), "emit": Color(0.08, 0.36, 0.55), "ring": Color(0.25, 0.86, 1.0, 0.68), "fire_a": Color(0.32, 0.90, 1.0), "fire_b": Color(0.06, 0.30, 0.55)},
	"boss_vaelor": {"scale": 1.94, "tint": Color(1.12, 1.05, 0.78), "emit": Color(0.32, 0.42, 0.78), "ring": Color(0.95, 0.82, 0.32, 0.70), "fire_a": Color(0.45, 0.85, 1.0), "fire_b": Color(0.95, 0.72, 0.18)},
	"boss_sovereign": {"scale": 2.22, "tint": Color(0.95, 0.70, 1.28), "emit": Color(0.48, 0.08, 0.72), "ring": Color(0.88, 0.26, 1.0, 0.78), "fire_a": Color(0.92, 0.36, 1.0), "fire_b": Color(0.38, 0.04, 0.62)},
}

var kind: String = "skeleton"
var _model_root: Node3D
var _anim: AnimationPlayer
var _aura_ring: MeshInstance3D
var _fire_fx: GPUParticles3D
var _orbit_props: Node3D
var _flash_mat: ShaderMaterial
var _current_anim: String = ""
var _state: String = "idle"
var _move_ratio: float = 0.0
var _time: float = 0.0
var _is_dead: bool = false
var _is_chilled: bool = false
var _base_scale: float = 1.08


func _ready() -> void:
	build(kind)


func build(k: String) -> void:
	kind = k
	for c in get_children():
		c.queue_free()
	_anim = null
	_model_root = null
	_orbit_props = null
	_current_anim = ""
	_is_dead = false
	_is_chilled = false

	var is_boss_rig := BOSS_STYLES.has(kind)
	_base_scale = float(BOSS_STYLES[kind]["scale"]) if is_boss_rig else (1.16 if kind == "wraith" else 1.08)
	var path: String = MODEL_PATHS.get(kind, MODEL_PATHS["skeleton"])
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		_model_root = packed.instantiate()
		_model_root.scale = Vector3(_base_scale, _base_scale, _base_scale)
		add_child(_model_root)
		_anim = _model_root.find_child("AnimationPlayer", true, false)

		if ResourceLoader.exists(FLASH_SHADER):
			_flash_mat = ShaderMaterial.new()
			_flash_mat.shader = load(FLASH_SHADER)
			_flash_mat.set_shader_parameter("flash_amount", 0.0)

		if kind == "npc_tomas":
			preload("res://scripts/visuals/hero_rig.gd").clean_extra_gear(_model_root, false)
		elif kind == "wraith":
			_apply_spectral_tint(_model_root)
		elif is_boss_rig:
			var st: Dictionary = BOSS_STYLES[kind]
			_apply_boss_tint(_model_root, st["tint"], st["emit"])
			_build_boss_silhouette_attachments(kind)
			_aura_ring = FXFactoryScript.make_ground_ring(1.65 if kind != "boss_sovereign" else 2.05, st["ring"])
			add_child(_aura_ring)
			_fire_fx = FXFactoryScript.make_fire_particles(Vector3(0, 1.4, 0), st["fire_a"], st["fire_b"], 1.45)
			_fire_fx.emitting = (kind == "boss_sovereign")
			add_child(_fire_fx)

		var start_clip := "Idle_Combat" if (kind in ["skeleton", "skeleton_rogue"] or is_boss_rig) else ("Spellcasting" if kind == "npc_mystic" else "Idle")
		_play_clip(start_clip, 0.0, true)

	# Grounded contact shadow decal
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var sr := 1.05 if is_boss_rig else 0.54
	cm.top_radius = sr
	cm.bottom_radius = sr
	cm.height = 0.015
	cm.radial_segments = 16
	sh.mesh = cm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.02, 0.02, 0.05, 0.40)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.position = Vector3(0, 0.02, 0)
	add_child(sh)


func _attach_prop(parent: Node3D, full_path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, s: float = 1.0) -> void:
	if not ResourceLoader.exists(full_path):
		return
	var inst: Node3D = load(full_path).instantiate()
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = Vector3(s, s, s)
	parent.add_child(inst)


func _build_boss_silhouette_attachments(boss_kind: String) -> void:
	if _model_root == null:
		return
	var skel: Skeleton3D = _model_root.find_child("Skeleton3D", true, false)
	var r_ba: BoneAttachment3D = null
	var l_ba: BoneAttachment3D = null
	if skel:
		var r_idx := skel.find_bone("handslot.r")
		if r_idx >= 0:
			r_ba = BoneAttachment3D.new()
			r_ba.bone_idx = r_idx
			skel.add_child(r_ba)
		var l_idx := skel.find_bone("handslot.l")
		if l_idx >= 0:
			l_ba = BoneAttachment3D.new()
			l_ba.bone_idx = l_idx
			skel.add_child(l_ba)

	_orbit_props = Node3D.new()
	add_child(_orbit_props)

	match boss_kind:
		"boss_warden":
			if r_ba: _attach_prop(r_ba, WPN_DIR + "sword_2handed_color.gltf", Vector3.ZERO, Vector3.ZERO, 1.15)
			if l_ba: _attach_prop(l_ba, WPN_DIR + "shield_spikes_color.gltf", Vector3.ZERO, Vector3.ZERO, 1.08)
			_attach_prop(self, HALLOWEEN_DIR + "skull_candle.gltf", Vector3(-0.78, 2.35, -0.15), Vector3.ZERO, 0.95)
			_attach_prop(self, HALLOWEEN_DIR + "skull_candle.gltf", Vector3(0.78, 2.35, -0.15), Vector3.ZERO, 0.95)
		"boss_matriarch":
			if r_ba: _attach_prop(r_ba, WPN_DIR + "staff.gltf", Vector3.ZERO, Vector3.ZERO, 1.2)
			if l_ba: _attach_prop(l_ba, HALLOWEEN_DIR + "lantern_hanging.gltf", Vector3(0, -0.35, 0), Vector3.ZERO, 0.85)
			_attach_prop(_orbit_props, HALLOWEEN_DIR + "shrine_candles.gltf", Vector3(0, 2.65, 0), Vector3.ZERO, 0.65)
		"boss_corsair":
			if r_ba: _attach_prop(r_ba, WPN_DIR + "axe_1handed.gltf", Vector3.ZERO, Vector3.ZERO, 1.18)
			if l_ba: _attach_prop(l_ba, WPN_DIR + "crossbow_1handed.gltf", Vector3.ZERO, Vector3(0, 90, 0), 1.05)
			_attach_prop(self, HALLOWEEN_DIR + "coffin_decorated.gltf", Vector3(0, 1.35, -0.75), Vector3(12, 0, 0), 0.55)
		"boss_vaelor":
			if r_ba: _attach_prop(r_ba, WPN_DIR + "wand.gltf", Vector3.ZERO, Vector3.ZERO, 1.25)
			if l_ba: _attach_prop(l_ba, WPN_DIR + "spellbook_open.gltf", Vector3(0, 0.15, 0), Vector3(0, 180, 0), 1.15)
			_attach_prop(_orbit_props, DUNGEON_DIR + "sword_shield_gold.gltf.glb", Vector3(0, 2.75, -0.45), Vector3.ZERO, 0.62)
		"boss_sovereign":
			if r_ba: _attach_prop(r_ba, WPN_DIR + "axe_2handed.gltf", Vector3.ZERO, Vector3.ZERO, 1.25)
			for i in range(4):
				var ang := i * PI * 0.5
				_attach_prop(_orbit_props, HALLOWEEN_DIR + "skull.gltf", Vector3(cos(ang) * 1.45, 2.55, sin(ang) * 1.45), Vector3(0, rad_to_deg(-ang), 0), 0.85)


func _apply_spectral_tint(node: Node) -> void:
	if node is MeshInstance3D:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.46, 0.24, 0.92, 0.72)
		mat.emission_enabled = true
		mat.emission = Color(0.38, 0.16, 0.85)
		mat.emission_energy_multiplier = 0.52
		mat.roughness = 0.42
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		node.material_override = mat
	for c in node.get_children():
		_apply_spectral_tint(c)


func _apply_boss_tint(node: Node, tint_col: Color, emit_col: Color) -> void:
	if node is MeshInstance3D:
		var src: Material = node.get_active_material(0)
		if src is StandardMaterial3D:
			var m: StandardMaterial3D = src.duplicate()
			m.albedo_color = m.albedo_color.darkened(0.38) * tint_col
			m.emission_enabled = true
			m.emission = emit_col
			m.emission_energy_multiplier = 0.58
			node.material_override = m
	for c in node.get_children():
		_apply_boss_tint(c, tint_col, emit_col)


func set_chill_tint(chilled: bool) -> void:
	_is_chilled = chilled
	if _model_root == null:
		return
	var frost_mat: StandardMaterial3D = null
	if chilled:
		frost_mat = StandardMaterial3D.new()
		frost_mat.albedo_color = Color(0.42, 0.86, 1.0, 0.36)
		frost_mat.emission_enabled = true
		frost_mat.emission = Color(0.35, 0.82, 1.0)
		frost_mat.emission_energy_multiplier = 0.9
		frost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		frost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi in _model_root.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = frost_mat


func set_state(state: String, move_ratio: float = 0.0) -> void:
	if _is_dead:
		return
	_state = state
	_move_ratio = clampf(move_ratio, 0.0, 1.0)
	var is_boss_rig := BOSS_STYLES.has(kind)
	match state:
		"windup":
			_play_clip("2H_Melee_Attack_Chop" if is_boss_rig else "1H_Melee_Attack_Chop", 0.08, false, 0.85)
		"stunned":
			_play_clip("Hit_A", 0.06, false, 0.9)
		"chase":
			_play_clip("Running_A", 0.14, true, 0.92 if is_boss_rig else 1.1)
		_:
			_play_clip("Idle_Combat" if kind != "npc_smith" else "Idle", 0.18, true, 1.0)


func play_death() -> void:
	_is_dead = true
	if _fire_fx:
		_fire_fx.emitting = false
	if _aura_ring:
		_aura_ring.visible = false
	if _orbit_props:
		_orbit_props.visible = false
	_play_clip("Death_A", 0.06, false, 1.1)


func set_phase_2(enabled: bool) -> void:
	if _fire_fx:
		_fire_fx.emitting = enabled
	if _aura_ring and _aura_ring.material_override is StandardMaterial3D:
		var m: StandardMaterial3D = _aura_ring.material_override
		m.emission_energy_multiplier = 3.6 if enabled else 1.8


func flash_hit() -> void:
	if _model_root == null or _is_dead:
		return
	var tw := create_tween()
	tw.tween_property(_model_root, "scale", Vector3(_base_scale * 1.10, _base_scale * 0.93, _base_scale * 1.10), 0.05)
	tw.tween_property(_model_root, "scale", Vector3(_base_scale, _base_scale, _base_scale), 0.09)
	if _flash_mat and not _is_chilled:
		_flash_mat.set_shader_parameter("flash_amount", 0.85)
		for mi in _model_root.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = _flash_mat
		var ftw := create_tween()
		ftw.tween_method(func(v: float) -> void:
			if _flash_mat:
				_flash_mat.set_shader_parameter("flash_amount", v)
		, 0.85, 0.0, 0.08)


func _process(delta: float) -> void:
	_time += delta
	if _model_root == null or _is_dead:
		return
	if kind == "wraith":
		_model_root.position.y = 0.25 + sin(_time * 2.8) * 0.14
	if _orbit_props:
		_orbit_props.rotation.y += delta * (1.2 if kind == "boss_sovereign" else 0.75)


func _play_clip(clip: String, blend: float, loop: bool, speed: float = 1.0) -> void:
	if _anim == null:
		return
	var actual := clip
	if not _anim.has_animation(actual):
		actual = "Idle" if _anim.has_animation("Idle") else ""
	if actual == "":
		return
	if _current_anim == actual and _anim.is_playing() and loop:
		return
	var res := _anim.get_animation(actual)
	if res:
		res.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	_anim.speed_scale = speed
	_anim.play(actual, blend)
	_current_anim = actual
