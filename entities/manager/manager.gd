class_name ManagerCharacter
extends Node3D

@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer") as AnimationPlayer


func _ready() -> void:
	_sync_animation_to_visibility()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_sync_animation_to_visibility()


func _sync_animation_to_visibility() -> void:
	if animation_player == null:
		return
	if is_visible_in_tree():
		if not animation_player.is_playing() and animation_player.has_animation(&"Idle"):
			animation_player.play(&"Idle")
	else:
		animation_player.pause()
