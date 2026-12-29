extends Area3D

## Reusable interactable prop for portals, Sanctuary stations, Healing Shrines,
## and Shadowborn-style environmental secrets (Relic Sword Pull, Sliding Wall Lever).

signal interacted(interactable: Node)

@export var interact_id: String = ""
@export var prompt_text: String = "[E] Interact"
@export var interact_type: String = "generic" # portal, shrine, skills, vendor, secret_sword, secret_lever
@export var target_zone: String = ""
@export var target_position: Vector3 = Vector3.ZERO
@export var one_shot: bool = false

var used: bool = false
var _label: Label3D


func _ready() -> void:
	_label = get_node_or_null("Label3D")
	if _label:
		_label.text = prompt_text


func set_used(val: bool) -> void:
	used = val
	if _label and used and one_shot:
		_label.text = "(Claimed)"


func can_interact() -> bool:
	return not (one_shot and used)


func trigger() -> void:
	if not can_interact():
		return
	if one_shot:
		set_used(true)
	interacted.emit(self)
