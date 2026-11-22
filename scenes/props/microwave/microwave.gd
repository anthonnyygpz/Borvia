class_name Microwave
extends StaticBody3D

const DOOR_OPEN_ANGLE_DEG: float = -100.0
const DOOR_ANIM_DURATION: float = 0.28

@onready var door_pivot: Node3D = $DoorPivot
@onready var interior_light: OmniLight3D = $InteriorLight
@onready var interactable: Interactable = $Interactable

var _is_open: bool = false
var _door_tween: Tween = null


func _ready() -> void:
	if interactable:
		interactable.interaction_executed.connect(_on_interacted)
		interactable.prompt_message = "Abrir microondas"
	if interior_light:
		interior_light.light_energy = 0.0


func _on_interacted(_player: Node3D) -> void:
	_is_open = not _is_open
	if _door_tween and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween().set_parallel(true)
	var target_rad: float = deg_to_rad(DOOR_OPEN_ANGLE_DEG) if _is_open else 0.0
	if door_pivot:
		_door_tween.tween_property(door_pivot, "rotation:y", target_rad, DOOR_ANIM_DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if interior_light:
		var target_energy: float = 0.85 if _is_open else 0.0
		_door_tween.tween_property(interior_light, "light_energy", target_energy, 0.18)
	if interactable:
		interactable.prompt_message = "Cerrar microondas" if _is_open else "Abrir microondas"
