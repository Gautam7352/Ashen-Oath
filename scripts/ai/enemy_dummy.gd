extends CharacterBody3D

## Enemy entity supporting stagger gauge, spectral resistance, and hit flash.

signal died(enemy_name: String, was_takedown: bool)

@export var enemy_name: String = "Crypt Skeleton"
@export var max_hp: int = 120
@export var max_stagger: float = 60.0
@export var armor: float = 25.0
@export var is_spectral: bool = false

var current_hp: int = 120
var current_stagger: float = 60.0
var is_dead: bool = false

@onready var _mesh: MeshInstance3D = $MeshInstance3D
@onready var _status_label: Label3D = $Label3D

var _base_material: StandardMaterial3D


func _ready() -> void:
	current_hp = max_hp
	current_stagger = max_stagger
	if _mesh and _mesh.material_override is StandardMaterial3D:
		_base_material = _mesh.material_override.duplicate()
		_mesh.material_override = _base_material
	_refresh_label()


func can_be_taken_down() -> bool:
	if is_dead:
		return false
	return current_stagger <= 0.0 or (float(current_hp) / float(max_hp)) <= 0.25


func apply_damage(amount: int, stagger_dmg: float, was_takedown: bool = false) -> void:
	if is_dead:
		return
	current_hp = maxi(0, current_hp - amount)
	current_stagger = maxf(0.0, current_stagger - stagger_dmg)
	_flash_hit()
	if current_hp <= 0:
		is_dead = true
		visible = false
		$CollisionShape3D.disabled = true
		died.emit(enemy_name, was_takedown)
	else:
		_refresh_label()


func _flash_hit() -> void:
	if not _base_material:
		return
	var orig := _base_material.albedo_color
	_base_material.albedo_color = Color(1.0, 0.9, 0.7)
	var tween := create_tween()
	tween.tween_property(_base_material, "albedo_color", orig, 0.12)


func _refresh_label() -> void:
	if not _status_label:
		return
	var tag := " [SPECTRAL]" if is_spectral else ""
	var exec := "\n[E] TAKEDOWN" if can_be_taken_down() else ""
	_status_label.text = "%s%s\nHP: %d/%d%s" % [enemy_name, tag, current_hp, max_hp, exec]
