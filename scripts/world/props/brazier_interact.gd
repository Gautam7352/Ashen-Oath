extends Area3D

## Twin/Triple Brazier seal switch: unlit dark iron bowl that roars to life with
## GPUParticles3D flames & light when activated by [E] or weapon hit!

signal brazier_lit(brazier_id: String, pos: Vector3)

const FXFactoryScript := preload("res://scripts/visuals/fx_factory.gd")
const MODEL_PATH := "res://assets/models/kaykit/dungeon/torch_lit.gltf.glb"

@export var brazier_id: String = ""
var is_lit: bool = false
var prompt_text: String = "[E] Light Seal Brazier"
var interact_type: String = "brazier"
var _fire: GPUParticles3D
var _light: OmniLight3D


func setup(bid: String, label_txt: String = "[E] Light Seal Brazier") -> void:
	brazier_id = bid
	prompt_text = label_txt
	add_to_group("interactables")
	if ResourceLoader.exists(MODEL_PATH):
		var inst: Node3D = load(MODEL_PATH).instantiate()
		inst.scale = Vector3(1.4, 1.4, 1.4)
		add_child(inst)
	_fire = FXFactoryScript.make_fire_particles(Vector3(0, 2.0, 0), Color(0.95, 0.72, 0.22), Color(0.95, 0.28, 0.08), 1.0)
	_fire.emitting = false
	add_child(_fire)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 2.3, 0)
	_light.light_color = Color(1.0, 0.68, 0.22)
	_light.light_energy = 0.0
	_light.omni_range = 16.0
	add_child(_light)


func can_interact() -> bool:
	return not is_lit


func light_now(silent: bool = false) -> void:
	if is_lit:
		return
	is_lit = true
	if _fire: _fire.emitting = true
	if _light: _light.light_energy = 3.8
	if not silent:
		brazier_lit.emit(brazier_id, global_position)
