extends StaticBody3D

## Invincible Blacksmith Training Dummy in Ashen Village showing live hit & DPS feedback!

signal dummy_hit(dmg: int, dps: float)

const MODEL_PATH := "res://assets/models/kaykit/skeletons/Skeleton_Minion.glb"

var _hits: Array[Dictionary] = []
var _rig_node: Node3D
var _dps_label: Label3D


func _ready() -> void:
	add_to_group("training_dummies")
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.5
	cs.height = 1.2
	col.shape = cs
	add_child(col)

	if ResourceLoader.exists(MODEL_PATH):
		_rig_node = load(MODEL_PATH).instantiate()
		_rig_node.position = Vector3(0, -1.0, 0)
		add_child(_rig_node)

	_dps_label = Label3D.new()
	_dps_label.position = Vector3(0, 1.9, 0)
	_dps_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dps_label.font_size = 28
	_dps_label.pixel_size = 0.0075
	_dps_label.outline_size = 7
	_dps_label.modulate = Color(1.0, 0.88, 0.35)
	_dps_label.text = "Training Dummy\n(Attack Me!)"
	add_child(_dps_label)


func take_training_hit(amount: int) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_hits.append({"t": now, "dmg": amount})
	_hits = _hits.filter(func(h: Dictionary) -> bool: return (now - float(h["t"])) <= 4.0)
	var total := 0
	for h in _hits:
		total += int(h["dmg"])
	var dps := float(total) / 4.0
	_dps_label.text = "Last: %d\nDPS: %.1f" % [amount, dps]
	if _rig_node:
		var tw := create_tween()
		tw.tween_property(_rig_node, "scale", Vector3(1.18, 0.88, 1.18), 0.05)
		tw.tween_property(_rig_node, "scale", Vector3(1.0, 1.0, 1.0), 0.09)
	dummy_hit.emit(amount, dps)
