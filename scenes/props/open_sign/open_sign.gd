class_name OpenSign
extends StaticBody3D

signal store_opened

const NEON_PATHS: Array[String] = [
	"SignPivot/NeonTop",
	"SignPivot/NeonBottom",
	"SignPivot/NeonLeft",
	"SignPivot/NeonRight",
]

@export var is_open: bool = false

@onready var sign_pivot: Node3D = $SignPivot
@onready var sign_light: OmniLight3D = $SignLight
@onready var label_status: Label3D = $SignPivot/LabelStatus3D
@onready var label_sub: Label3D = $SignPivot/LabelSub3D
@onready var label_hint: Label3D = $LabelHint3D
@onready var audio_switch: AudioStreamPlayer3D = $AudioSwitch
@onready var interactable: Interactable = $Interactable

var _neon_mat: StandardMaterial3D = null
var _sway_tween: Tween = null


func _ready() -> void:
	add_to_group("open_sign")
	if sign_light:
		sign_light.add_to_group("exclude_blackout")

	var first_neon: MeshInstance3D = get_node_or_null(NEON_PATHS[0]) as MeshInstance3D
	if first_neon and first_neon.material_override is StandardMaterial3D:
		_neon_mat = (first_neon.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		for path: String in NEON_PATHS:
			var tube: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
			if tube:
				tube.material_override = _neon_mat

	if interactable:
		interactable.interaction_executed.connect(_on_interacted)
	_apply_visual_state(false)


func _on_interacted(_player: Node3D) -> void:
	open_store()


func open_store() -> void:
	if is_open:
		return
	is_open = true
	if audio_switch:
		audio_switch.pitch_scale = 1.08
		audio_switch.play()
	_apply_visual_state(true)
	store_opened.emit()


func _apply_visual_state(animate: bool) -> void:
	var neon_color: Color = Color(0.18, 0.96, 0.48) if is_open else Color(1.0, 0.18, 0.15)
	var text_outline: Color = Color(0.02, 0.24, 0.1, 0.85) if is_open else Color(0.26, 0.02, 0.02, 0.85)

	if _neon_mat:
		_neon_mat.albedo_color = neon_color
		_neon_mat.emission = neon_color
		_neon_mat.emission_energy_multiplier = 3.2 if is_open else 2.4

	if sign_light:
		sign_light.light_color = neon_color
		sign_light.light_energy = 0.95 if is_open else 0.7

	if label_status:
		label_status.text = "ABIERTO" if is_open else "CERRADO"
		label_status.modulate = neon_color
		label_status.outline_modulate = text_outline

	if label_sub:
		label_sub.text = "24 HORAS" if is_open else "TURNO NOCTURNO"
		label_sub.modulate = Color(0.84, 0.98, 0.88, 0.92) if is_open else Color(0.95, 0.72, 0.65, 0.9)

	if label_hint:
		label_hint.visible = false

	if interactable:
		interactable.action_enabled = not is_open
		interactable.prompt_message = "Tienda abierta" if is_open else "Voltear letrero a ABIERTO"

	if animate and sign_pivot:
		_play_flip_and_flicker()


func _play_flip_and_flicker() -> void:
	if _sway_tween and _sway_tween.is_valid():
		_sway_tween.kill()
	_sway_tween = create_tween()
	_sway_tween.tween_property(sign_pivot, "rotation:y", TAU, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sway_tween.tween_property(sign_pivot, "rotation:x", 0.12, 0.14).set_ease(Tween.EASE_OUT)
	_sway_tween.tween_property(sign_pivot, "rotation:x", -0.07, 0.18).set_ease(Tween.EASE_IN_OUT)
	_sway_tween.tween_property(sign_pivot, "rotation:x", 0.03, 0.18).set_ease(Tween.EASE_IN_OUT)
	_sway_tween.tween_property(sign_pivot, "rotation:x", 0.0, 0.2).set_ease(Tween.EASE_OUT)

	if _neon_mat and sign_light:
		var flick := create_tween()
		flick.tween_callback(func() -> void:
			_neon_mat.emission_energy_multiplier = 0.4
			sign_light.light_energy = 0.15
		)
		flick.tween_interval(0.06)
		flick.tween_callback(func() -> void:
			_neon_mat.emission_energy_multiplier = 3.6
			sign_light.light_energy = 1.1
		)
		flick.tween_interval(0.05)
		flick.tween_callback(func() -> void:
			_neon_mat.emission_energy_multiplier = 0.8
			sign_light.light_energy = 0.25
		)
		flick.tween_interval(0.06)
		flick.tween_callback(func() -> void:
			_neon_mat.emission_energy_multiplier = 3.2
			sign_light.light_energy = 0.95
		)
