class_name PowerLeverInteractable
extends Interactable

@export var power_node: Node3D


func _ready() -> void:
	super._ready()
	if not power_node and get_parent() is Node3D:
		power_node = get_parent() as Node3D


func can_interact_with(collider: Node) -> bool:
	if power_node and not bool(power_node.get("allow_toggle")) and power_node.get("is_power_on") == true:
		return false
	return super.can_interact_with(collider)


func interact(player: Node3D) -> void:
	if not player_in_range and not player_looking:
		return
	if power_node:
		if bool(power_node.get("allow_toggle")) and power_node.has_method("toggle_power"):
			power_node.call("toggle_power", player)
		elif power_node.has_method("restore_power"):
			power_node.call("restore_power", player)
	interaction_executed.emit(player)
