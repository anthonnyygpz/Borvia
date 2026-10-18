@tool
class_name RotateComponent
extends InteractionComponent

@export var rotation_target: Vector3 = Vector3(0, 90, 0)
@export var duration: float = 1.0
@export var toggle: bool = true
@export var target_node: NodePath
@export var relative: bool = false

var is_rotated: bool = false
var rotation_initial: Vector3
var initialized: bool = false


func execute(_target: Node, _player: Node3D) -> void:
	var node_to_rotate := _resolve_target(_target)
	if not node_to_rotate:
		return

	if not initialized:
		rotation_initial = node_to_rotate.rotation_degrees
		initialized = true

	var rot_final: Vector3
	if relative:
		rot_final = rotation_initial + rotation_target if not is_rotated else rotation_initial
	else:
		rot_final = rotation_target if not is_rotated else rotation_initial

	var tween := make_tween(node_to_rotate)
	tween.tween_property(node_to_rotate, "rotation_degrees", rot_final, duration)

	if toggle:
		is_rotated = not is_rotated


func _resolve_target(fallback: Node) -> Node3D:
	if target_node:
		return get_node_or_null(target_node) as Node3D
	return fallback as Node3D
