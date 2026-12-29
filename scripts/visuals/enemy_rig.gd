class_name EnemyRig
extends Node3D

## Commercial-grade rigged & animated 3D enemies, Boss & Hub NPCs using CC0 KayKit GLB models:
##   - "skeleton"      : Skeleton_Warrior.glb
##   - "skeleton_rogue": Skeleton_Rogue.glb
##   - "wraith"        : Skeleton_Mage.glb with ethereal translucent violet shader & hover bob!
##   - "boss_warden"   : Towering 1.85x obsidian-and-crimson Skeleton King with flame aura!
##   - "npc_smith"     : Barbarian.glb beside the forge
##   - "npc_mystic"    : Mage.glb beside the Mystic Altar

const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")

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
var _current_anim: String = ""
var _state: String = "idle"
var _move_ratio: float = 0.0
var _time: float = 0.0
var _is_dead: bool = false
var _base_scale: float = 1.08


func _ready() -> void:
	build(kind)


func build(k: String) -> void:
	kind = k
	for c in get_children():
		c.queue_free()
	_anim = null
	_model_root = null
	_current_anim = ""
	_is_dead = false

	var is_boss_rig := BOSS_STYLES.has(kind)
	_base_scale = float(BOSS_STYLES[kind]["scale"]) if is_boss_rig else (1.16 if kind == "wraith" else 1.08)
	var path: String = MODEL_PATHS.get(kind, MODEL_PATHS["skeleton"])
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		_model_root = packed.instantiate()
		_model_root.scale = Vector3(_base_scale, _base_scale, _base_scale)
		add_child(_model_root)
		_anim = _model_root.find_child("AnimationPlayer", true, false)

		if kind == "wraith":
			_apply_spectral_tint(_model_root)
		elif is_boss_rig:
			var st: Dictionary = BOSS_STYLES[kind]
			_apply_boss_tint(_model_root, st["tint"], st["emit"])
			_aura_ring = FXFactoryScript.make_ground_ring(1.65 if kind != "boss_sovereign" else 2.05, st["ring"])
			add_child(_aura_ring)
			_fire_fx = FXFactoryScript.make_fire_particles(Vector3(0, 1.4, 0), st["fire_a"], st["fire_b"], 1.45)
			_fire_fx.emitting = (kind == "boss_sovereign")
			add_child(_fire_fx)

		var start_clip := "Idle_Combat" if (kind in ["skeleton", "skeleton_rogue"] or is_boss_rig) else ("Spellcasting" if kind == "npc_mystic" else "Idle")
		_play_clip(start_clip, 0.0, true)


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


func _process(delta: float) -> void:
	_time += delta
	if _model_root == null or _is_dead:
		return
	if kind == "wraith":
		_model_root.position.y = 0.25 + sin(_time * 2.8) * 0.14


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
