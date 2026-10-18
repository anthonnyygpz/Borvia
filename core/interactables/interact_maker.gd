class_name InteractMaker
extends StaticBody3D

@export var interactable: Interactable


func interact(player: Node3D) -> void:
	if interactable:
		interactable.interact(player)
