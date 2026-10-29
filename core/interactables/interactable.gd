class_name Interactable
extends Area3D

signal interaction_executed(player: Node3D)

@export var prompt_label: Label3D ## Label para mostrar [E] u O
@export var interact_body: CollisionObject3D ## Collider específico que activa este interactuable al apuntarlo

var player_in_range: bool = false
var player_looking: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	if prompt_label:
		prompt_label.visible = false
		prompt_label.text = "O"


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = true
		_update_prompt()


func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_in_range = false
		player_looking = false
		_update_prompt()


func set_looking(looking: bool) -> void:
	if looking:
		player_looking = true
	else:
		player_looking = false
	_update_prompt()


func can_interact_with(collider: Node) -> bool:
	if interact_body:
		return interact_body == collider
	if collider is InteractMaker:
		return (collider as InteractMaker).interactable == self
	return get_parent() == collider


func _update_prompt() -> void:
	if not prompt_label:
		return

	if not player_in_range:
		prompt_label.visible = false
	elif player_looking:
		prompt_label.text = "[E]"
		prompt_label.visible = true
	else:
		prompt_label.text = "O"
		prompt_label.visible = true


func interact(player: Node3D) -> void:
	if not player_in_range:
		return

	var target = get_parent()

	for child in get_children():
		if child is InteractionComponent:
			child.execute(target, player)

	interaction_executed.emit(player)
