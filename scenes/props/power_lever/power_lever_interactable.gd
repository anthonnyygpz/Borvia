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
	if power_node == null:
		interaction_executed.emit(player)
		return

	var turning_on: bool = not bool(power_node.get("is_power_on"))
	var activate_cb: Callable = func() -> void:
		if not is_instance_valid(power_node):
			return
		if bool(power_node.get("allow_toggle")) and power_node.has_method("toggle_power"):
			power_node.call("toggle_power", player)
		elif power_node.has_method("restore_power"):
			power_node.call("restore_power", player)
		interaction_executed.emit(player)

	if player and player.has_method("play_lever_pull_animation") and power_node is PowerLever:
		var lever: PowerLever = power_node as PowerLever
		var grip_pos: Vector3 = lever.get_grip_world_position()
		var look_info: Dictionary = lever.get_post_activation_look_target()
		var has_look: bool = bool(look_info.get("valid", false))
		var look_pos: Vector3 = look_info.get("position", Vector3.ZERO) as Vector3
		player.call("play_lever_pull_animation", grip_pos, turning_on, activate_cb, look_pos, has_look)
		return

	activate_cb.call()
