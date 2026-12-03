@tool
class_name InteriorDoor
extends Node3D

signal door_opened
signal door_closed

@export_group("Appearance")
@export var door_color: Color = Color(0.28, 0.3, 0.31, 1.0):
	set(value):
		door_color = value
		_apply_appearance()

@export var frame_color: Color = Color(0.14, 0.15, 0.16, 1.0):
	set(value):
		frame_color = value
		_apply_appearance()

@export var door_sign_text: String = "":
	set(value):
		door_sign_text = value
		_apply_appearance()

@export_group("Behavior")
@export_range(-120.0, 120.0, 1.0) var open_angle_degrees: float = 95.0
@export_range(0.15, 1.5, 0.05) var animation_duration: float = 0.55
@export var is_locked: bool = false
@export var open_sound: AudioStream
@export var close_sound: AudioStream

@onready var hinge_pivot: Node3D = $HingePivot
@onready var interactable: Interactable = $HingePivot/DoorLeaf/Interactable
@onready var audio_player: AudioStreamPlayer3D = $AudioPlayerDoor

var is_open: bool = false
var _tween: Tween = null
var _door_material: StandardMaterial3D = null
var _frame_material: StandardMaterial3D = null


func _ready() -> void:
	_apply_appearance()
	if Engine.is_editor_hint():
		return
	if interactable:
		interactable.interaction_executed.connect(_on_interaction_executed)
	_update_prompt()


func toggle_door() -> void:
	if is_locked:
		return
	if _tween and _tween.is_running():
		return

	is_open = not is_open
	_play_sound(open_sound if is_open else close_sound, 0.82 if is_open else 0.76)

	var target_yaw: float = deg_to_rad(open_angle_degrees) if is_open else 0.0
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(hinge_pivot, "rotation:y", target_yaw, animation_duration)

	_update_prompt()
	if is_open:
		door_opened.emit()
	else:
		door_closed.emit()


func slam_shut() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	is_open = false
	_play_sound(close_sound, 0.68)
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_IN)
	_tween.set_trans(Tween.TRANS_EXPO)
	_tween.tween_property(hinge_pivot, "rotation:y", 0.0, 0.22)
	_update_prompt()
	door_closed.emit()


func open_for_peek(play_creak: bool = false) -> void:
	if is_open or is_locked:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	is_open = true
	if play_creak:
		_play_sound(open_sound, 0.58)
	var target_yaw: float = deg_to_rad(open_angle_degrees)
	_tween = create_tween()
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.tween_property(hinge_pivot, "rotation:y", target_yaw, 0.9)
	_update_prompt()
	door_opened.emit()


func _on_interaction_executed(_player: Node3D) -> void:
	toggle_door()


func _update_prompt() -> void:
	if not interactable:
		return
	if is_locked:
		interactable.prompt_message = "Puerta cerrada con llave"
	elif is_open:
		interactable.prompt_message = "Cerrar puerta"
	else:
		interactable.prompt_message = "Abrir puerta"


func _play_sound(stream: AudioStream, pitch: float) -> void:
	if audio_player == null or stream == null:
		return
	audio_player.stream = stream
	audio_player.pitch_scale = pitch
	audio_player.play()


func _apply_appearance() -> void:
	if not is_inside_tree():
		return

	var door_panel: MeshInstance3D = get_node_or_null("HingePivot/DoorLeaf/DoorPanel") as MeshInstance3D
	if door_panel:
		if _door_material == null:
			var base_mat: Material = door_panel.get_surface_override_material(0)
			if base_mat is StandardMaterial3D:
				_door_material = base_mat.duplicate() as StandardMaterial3D
			else:
				_door_material = StandardMaterial3D.new()
		_door_material.albedo_color = door_color
		door_panel.set_surface_override_material(0, _door_material)

	var frame_root: Node3D = get_node_or_null("DoorFrame") as Node3D
	if frame_root:
		if _frame_material == null:
			_frame_material = StandardMaterial3D.new()
			_frame_material.metallic = 0.25
			_frame_material.roughness = 0.62
		_frame_material.albedo_color = frame_color
		for child: Node in frame_root.get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).set_surface_override_material(0, _frame_material)

	var sign_front: Node3D = get_node_or_null("HingePivot/DoorLeaf/SignPlateFront") as Node3D
	var sign_back: Node3D = get_node_or_null("HingePivot/DoorLeaf/SignPlateBack") as Node3D
	var show_sign: bool = not door_sign_text.strip_edges().is_empty()
	if sign_front:
		sign_front.visible = show_sign
		var lbl_f: Label3D = sign_front.get_node_or_null("LabelSign") as Label3D
		if lbl_f:
			lbl_f.text = door_sign_text
	if sign_back:
		sign_back.visible = show_sign
		var lbl_b: Label3D = sign_back.get_node_or_null("LabelSign") as Label3D
		if lbl_b:
			lbl_b.text = door_sign_text
