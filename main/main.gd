extends Node3D

func _ready() -> void:
	# Ahora iniciamos en el menú principal
	get_tree().call_deferred("change_scene_to_file", "res://scenes/ui/main_menu/main_menu.tscn")
