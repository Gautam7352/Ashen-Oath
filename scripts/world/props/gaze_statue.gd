extends CharacterBody3D

## Shadowborn-signature Weeping Statue (Gaze-Freeze Puzzle Hazard)!
## Moves toward the player ONLY when the player turns away from it.
## Looking directly at it freezes it stone-cold with a subtle cyan sheen!

@export var move_speed: float = 4.6
@export var damage: int = 18

var _player: Node3D = null
var _cd: float = 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	add_to_group("gaze_statues")
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.55
	cs.height = 1.6
	col.shape = cs
	add_child(col)

	var path := "res://assets/models/kaykit/halloween/shrine.gltf"
	var mesh_root: Node3D
	if ResourceLoader.exists(path):
		mesh_root = load(path).instantiate()
		mesh_root.scale = Vector3(1.25, 1.45, 1.25)
		mesh_root.position = Vector3(0, -1.0, 0)
		add_child(mesh_root)
		_mat = StandardMaterial3D.new()
		_mat.albedo_color = Color(0.56, 0.58, 0.66)
		_mat.roughness = 0.65
		_tint(mesh_root, _mat)


func _tint(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_override = m
	for c in n.get_children():
		_tint(c, m)


func set_player_ref(p: Node3D) -> void:
	_player = p


static func is_player_looking_at(player_pos: Vector3, player_yaw: float, statue_pos: Vector3) -> bool:
	var fwd := Vector3(sin(player_yaw), 0.0, cos(player_yaw)).normalized()
	var to_statue := statue_pos - player_pos
	to_statue.y = 0.0
	if to_statue.length_squared() < 0.01:
		return true
	return fwd.dot(to_statue.normalized()) > 0.35


func _physics_process(delta: float) -> void:
	if _player == null or _player.get("is_dead") == true or _player.get("input_blocked") == true:
		return
	var d := global_position.distance_to(_player.global_position)
	if d > 15.0:
		return
	_cd = maxf(0.0, _cd - delta)
	var watched := is_player_looking_at(_player.global_position, _player.rotation.y, global_position)
	if _mat:
		_mat.albedo_color = Color(0.45, 0.68, 0.85) if watched else Color(0.75, 0.38, 0.42)
	if watched:
		velocity = Vector3.ZERO
		return
	var dir := (_player.global_position - global_position)
	dir.y = 0.0
	velocity = dir.normalized() * move_speed
	move_and_slide()
	if d < 1.55 and _cd <= 0.0:
		_cd = 1.4
		_player.take_damage(damage, "Weeping Statue")
