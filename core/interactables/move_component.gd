@tool
class_name MoveComponent
extends InteractionComponent

@export var position_offset: Vector3 = Vector3(0.0, 2.0, 0.0)
@export var duration: float = 1.0
@export var toggle: bool = true
@export var relative: bool = true
@export var target_node: NodePath
@export var auto_return: bool = false

var is_moved: bool = false
var position_initial: Vector3
var initialized: bool = false


func execute(_target: Node, _player: Node3D) -> void:
	var node_to_move := _resolve_target(_target)
	if not node_to_move:
		return

	if not initialized:
		position_initial = node_to_move.position
		initialized = true

	var pulled := position_initial + position_offset if relative else position_offset
	var tween := make_tween(node_to_move)

	if auto_return:
		tween.tween_property(node_to_move, "position", pulled, duration)
		tween.tween_property(node_to_move, "position", position_initial, duration)
		return

	var position_final := pulled if not is_moved else position_initial
	tween.tween_property(node_to_move, "position", position_final, duration)

	if toggle:
		is_moved = not is_moved


func _resolve_target(fallback: Node) -> Node3D:
	if target_node:
		return get_node_or_null(target_node) as Node3D
	return fallback as Node3D
