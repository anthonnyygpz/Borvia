extends Node3D

func _ready() -> void:
	# await get_tree().create_timer(0.0).timeout
	get_tree().call_deferred("change_scene_to_file", "res://scenes/levels/oxxo_level/oxxo_level.tscn")
