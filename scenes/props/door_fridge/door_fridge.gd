class_name DoorFridge
extends Node3D

@onready var interactable_door: Interactable = $Interactable
@onready var rotate_component: RotateComponent = $Interactable/RotateComponent
@onready var interact_maker_shape: CollisionShape3D = $InteractMakerDrinks/CollisionShape3D

var _was_open: bool = false


func _ready() -> void:
	_was_open = rotate_component.is_rotated if rotate_component else false
	_apply_state(_was_open)


func _process(_delta: float) -> void:
	if not rotate_component:
		return
	var is_open: bool = rotate_component.is_rotated
	if is_open != _was_open:
		_was_open = is_open
		_apply_state(is_open)


func _apply_state(is_open: bool) -> void:
	if interactable_door:
		interactable_door.prompt_message = "Cerrar refrigerador" if is_open else "Abrir refrigerador"
	if interact_maker_shape:
		interact_maker_shape.set_deferred("disabled", not is_open)
