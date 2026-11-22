class_name Interactable
extends Area3D

signal interaction_executed(player: Node3D)

@export var prompt_label: Label3D
@export var interact_body: CollisionObject3D
@export var prompt_message: String = ""
@export var show_world_prompt: bool = false
@export var action_enabled: bool = true

var player_in_range: bool = false
var player_looking: bool = false
var current_player: Node3D = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if prompt_label:
		prompt_label.visible = false
		prompt_label.text = "O"


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = true
		current_player = body
		_update_prompt()


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		player_looking = false
		current_player = null
		_update_prompt()


func set_looking(looking: bool, player: Node3D = null) -> void:
	player_looking = looking
	if player != null:
		current_player = player
	elif not looking:
		current_player = null
	_update_prompt()


func can_interact_with(collider: Node) -> bool:
	if interact_body:
		return interact_body == collider
	if collider is InteractMaker:
		return (collider as InteractMaker).interactable == self
	return get_parent() == collider


func can_execute_action(_player: Node3D) -> bool:
	return action_enabled


func _update_prompt() -> void:
	if not prompt_label:
		return
	if not show_world_prompt:
		prompt_label.visible = false
		return

	if not player_in_range and not player_looking:
		prompt_label.visible = false
	elif player_looking:
		prompt_label.text = "[E] " + prompt_message if not prompt_message.is_empty() else "[E]"
		prompt_label.visible = true
	else:
		prompt_label.text = "O"
		prompt_label.visible = true


func interact(player: Node3D) -> void:
	if not player_in_range and not player_looking:
		return
	force_interact(player)


func force_interact(player: Node3D = null) -> void:
	var target: Node = get_parent()

	for child: Node in get_children():
		if child is InteractionComponent:
			child.execute(target, player)

	interaction_executed.emit(player)
