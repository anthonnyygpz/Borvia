class_name PlayerCharacter
extends Node3D

const FIRST_PERSON_HIDDEN_LAYER: int = 1024

@onready var body_root: Node3D = $BodyRoot
@onready var player_model: Node3D = $BodyRoot/PlayerModel

var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _body_base_y: float = 0.0


func _ready() -> void:
	if body_root:
		_body_base_y = body_root.position.y
	if player_model:
		_apply_first_person_layer(player_model, FIRST_PERSON_HIDDEN_LAYER)


func set_arms_first_person_hidden(_hidden: bool) -> void:
	pass


func update_locomotion(
	delta: float,
	horiz_speed: float,
	is_running: bool,
	on_floor: bool,
	_carrying_box: bool,
	_flashlight_on: bool,
) -> void:
	if body_root == null:
		return

	var smooth: float = 1.0 - exp(-12.0 * delta)
	var is_moving: bool = on_floor and horiz_speed > 0.2

	if is_moving:
		var freq: float = 4.2 if is_running else 3.5
		_walk_phase += delta * horiz_speed * freq
		var bob: float = absf(sin(_walk_phase)) * (0.03 if is_running else 0.02)
		var sway: float = -sin(_walk_phase) * (0.045 if is_running else 0.028)
		var lean: float = 0.04 if is_running else 0.015
		body_root.position.y = lerpf(body_root.position.y, _body_base_y + bob, smooth)
		body_root.rotation.y = lerpf(body_root.rotation.y, sway, smooth)
		body_root.rotation.x = lerpf(body_root.rotation.x, lean, smooth)
	else:
		_idle_phase += delta * 1.8
		var idle_smooth: float = 1.0 - exp(-8.0 * delta)
		var breath: float = sin(_idle_phase) * 0.005
		body_root.position.y = lerpf(body_root.position.y, _body_base_y + breath, idle_smooth)
		body_root.rotation.y = lerpf(body_root.rotation.y, 0.0, idle_smooth)
		body_root.rotation.x = lerpf(body_root.rotation.x, 0.0, idle_smooth)


func _apply_first_person_layer(node: Node, target_layer: int) -> void:
	if node is MeshInstance3D:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		mesh_instance.layers = target_layer
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for child: Node in node.get_children():
		_apply_first_person_layer(child, target_layer)
