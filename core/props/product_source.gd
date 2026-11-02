class_name ProductSource
extends Node3D

@export var product_name: String = ""


func _enter_tree() -> void:
	add_to_group("product_source")


func _exit_tree() -> void:
	remove_from_group("product_source")
