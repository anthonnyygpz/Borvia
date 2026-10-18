@tool
class_name ScaleComponent
extends InteractionComponent

@export var scale_target: Vector3 = Vector3(2, 2, 2)
@export var duration: float = 0.5
@export var toggle: bool = true
@export var target_node: NodePath
@export var relative: bool = false

var is_scaled: bool = false
var scale_initial: Vector3
var initialized: bool = false


func execute(_target: Node, _player: Node3D) -> void:
	var node_to_scale := _resolve_target(_target)
	if not node_to_scale:
		return

	if not initialized:
		scale_initial = node_to_scale.scale
		initialized = true

	var scaled := scale_initial * scale_target if relative else scale_target
	var scale_final := scaled if not is_scaled else scale_initial

	var tween := make_tween(node_to_scale)
	tween.tween_property(node_to_scale, "scale", scale_final, duration)

	if toggle:
		is_scaled = not is_scaled


func _resolve_target(fallback: Node) -> Node3D:
	if target_node:
		return get_node_or_null(target_node) as Node3D
	return fallback as Node3D
