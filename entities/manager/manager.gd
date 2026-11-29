class_name ManagerCharacter
extends Node3D

@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer") as AnimationPlayer


func _ready() -> void:
	if animation_player and animation_player.has_animation(&"Idle"):
		animation_player.play(&"Idle")
