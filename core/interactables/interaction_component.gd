@tool
class_name InteractionComponent
extends Node

@export var easing: Tween.EaseType = Tween.EASE_IN_OUT
@export var transition: Tween.TransitionType = Tween.TRANS_CUBIC
@export var preview: bool:
	get:
		return false
	set(value):
		if not value or not Engine.is_editor_hint() or not is_inside_tree():
			return
		var host := get_parent()
		var target: Node = host.get_parent() if host else null
		execute(target, null)

var _tween: Tween


func execute(_target: Node, _player: Node3D) -> void:
	pass


func resolve_node(path: NodePath, fallback: Node) -> Node:
	if path.is_empty():
		return fallback
	return get_node_or_null(path)


func make_tween(node: Node) -> Tween:
	if _tween and is_instance_valid(_tween):
		_tween.kill()
	_tween = node.create_tween()
	_tween.set_ease(easing)
	_tween.set_trans(transition)
	return _tween
