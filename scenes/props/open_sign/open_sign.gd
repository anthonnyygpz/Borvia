class_name OpenSign
extends StaticBody3D

signal store_opened

@export var is_open: bool = false

@onready var sign_pivot: Node3D = $SignPivot
@onready var board_mesh: MeshInstance3D = $SignPivot/BoardMesh
@onready var sign_light: OmniLight3D = $SignLight
@onready var label_status: Label3D = $SignPivot/LabelStatus3D
@onready var label_sub: Label3D = $SignPivot/LabelSub3D
@onready var label_hint: Label3D = $LabelHint3D
@onready var audio_switch: AudioStreamPlayer3D = $AudioSwitch
@onready var interactable: Interactable = $Interactable

var _board_mat: StandardMaterial3D
var _bob_time: float = 0.0


func _ready() -> void:
	add_to_group("open_sign")
	if sign_light:
		sign_light.add_to_group("exclude_blackout")
	if board_mesh and board_mesh.material_override is StandardMaterial3D:
		_board_mat = (board_mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		board_mesh.material_override = _board_mat
	if interactable:
		interactable.interaction_executed.connect(_on_interacted)
	_apply_visual_state(false)


func _process(delta: float) -> void:
	if not is_open and label_hint and label_hint.visible:
		_bob_time += delta * 3.2
		label_hint.position.y = 0.34 + sin(_bob_time) * 0.035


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
	if sign_pivot and animate:
		sign_pivot.rotation.y = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(sign_pivot, "rotation:y", TAU, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var main_color: Color = Color(0.18, 0.98, 0.42) if is_open else Color(0.98, 0.18, 0.18)
	var board_color: Color = Color(0.04, 0.22, 0.09) if is_open else Color(0.24, 0.04, 0.04)

	if _board_mat:
		_board_mat.albedo_color = board_color
		_board_mat.emission_enabled = true
		_board_mat.emission = main_color
		_board_mat.emission_energy_multiplier = 0.75 if is_open else 0.55

	if sign_light:
		sign_light.light_color = main_color
		sign_light.light_energy = 0.85 if is_open else 0.65

	if label_status:
		label_status.text = "ABIERTO" if is_open else "CERRADO"
		label_status.modulate = main_color

	if label_sub:
		label_sub.text = "24 HORAS - PASE" if is_open else "ACTIVA CON [E] PARA ABRIR"
		label_sub.modulate = Color(0.85, 1.0, 0.88) if is_open else Color(1.0, 0.85, 0.45)

	if label_hint:
		label_hint.visible = not is_open

	if interactable:
		interactable.prompt_message = "" if is_open else "Cambiar cartel a ABIERTO (Recibir clientes)"
