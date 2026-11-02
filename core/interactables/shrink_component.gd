@tool
class_name ShrinkComponent
extends InteractionComponent

@export_range(1, 20, 1) var pulls: int = 4
@export var duration: float = 0.35
@export var target_node: NodePath

var _pulls_used: int = 0
var _scale_initial: Vector3
var _initialized: bool = false


func execute(_target: Node, _player: Node3D) -> void:
	var mesh := resolve_node(target_node, _target) as Node3D
	if mesh == null or _pulls_used >= pulls:
		return

	if not _initialized:
		_scale_initial = mesh.scale
		_initialized = true

	_pulls_used += 1
	var remaining := float(pulls - _pulls_used) / float(pulls)
	var scale_final := _scale_initial
	scale_final.y *= remaining
	var tween := make_tween(mesh)
	tween.tween_property(mesh, "scale", scale_final, duration)
	if _pulls_used < pulls:
		return
	mesh.set_meta(&"dispenser_empty", true)
	tween.finished.connect(_hide_mesh.bind(mesh))


func _hide_mesh(mesh: Node3D) -> void:
	if not is_instance_valid(mesh):
		return
	mesh.visible = false


func can_refill() -> bool:
	return _pulls_used > 0


func refill(target: Node) -> void:
	refill_amount(target, pulls)


func refill_amount(target: Node, amount: int) -> void:
	var mesh := resolve_node(target_node, target) as Node3D
	_pulls_used = maxi(_pulls_used - amount, 0)
	if mesh:
		if not _initialized:
			_scale_initial = mesh.scale
			_initialized = true
		var remaining := float(pulls - _pulls_used) / float(pulls)
		var scale_final := _scale_initial
		scale_final.y *= remaining
		mesh.scale = scale_final
		mesh.visible = true
		if _pulls_used < pulls and mesh.has_meta(&"dispenser_empty"):
			mesh.remove_meta(&"dispenser_empty")


func get_pulls_remaining() -> int:
	return maxi(pulls - _pulls_used, 0)


func is_empty() -> bool:
	return _pulls_used >= pulls
