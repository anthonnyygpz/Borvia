class_name ManagerCharacter
extends Node3D

@onready var body_root: Node3D = $BodyRoot
@onready var head_pivot: Node3D = $BodyRoot/HeadPivot

var _idle_time: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	if body_root:
		_base_y = body_root.position.y


func _process(delta: float) -> void:
	if not visible:
		return
	_idle_time += delta
	if body_root:
		body_root.position.y = _base_y + sin(_idle_time * 1.7) * 0.006
	if head_pivot:
		head_pivot.rotation.y = sin(_idle_time * 0.6) * 0.06
		head_pivot.rotation.x = sin(_idle_time * 1.1) * 0.025
