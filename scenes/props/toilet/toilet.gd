class_name Toilet
extends Node3D

signal lid_toggled(is_up: bool)

const OPEN_ANGLE_DEGREES: float = -88.0
const ANIMATION_DURATION: float = 0.35

@export var toggle_sound: AudioStream

@onready var lid_pivot: Node3D = $LidPivot
@onready var interactable: Interactable = $Body/Interactable
@onready var audio_player: AudioStreamPlayer3D = $AudioPlayerToilet

var is_lid_up: bool = false
var _tween: Tween = null


func _ready() -> void:
	if interactable:
		interactable.interaction_executed.connect(_on_interaction_executed)
	_update_prompt()


func toggle_lid() -> void:
	if _tween and _tween.is_running():
		return

	is_lid_up = not is_lid_up
	if audio_player and toggle_sound:
		audio_player.stream = toggle_sound
		audio_player.pitch_scale = 1.15 if is_lid_up else 0.92
		audio_player.play()

	var target_x: float = deg_to_rad(OPEN_ANGLE_DEGREES) if is_lid_up else 0.0
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_OUT if is_lid_up else Tween.EASE_IN)
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(lid_pivot, "rotation:x", target_x, ANIMATION_DURATION)

	_update_prompt()
	lid_toggled.emit(is_lid_up)


func _on_interaction_executed(_player: Node3D) -> void:
	toggle_lid()


func _update_prompt() -> void:
	if not interactable:
		return
	interactable.prompt_message = "Bajar tapa del baño" if is_lid_up else "Subir tapa del baño"
