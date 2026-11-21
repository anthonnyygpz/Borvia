@tool
class_name ProductBox
extends StaticBody3D

@export var product_name: String = "":
	set(value):
		product_name = value
		_update_labels()
		_update_interactable()
@export var box_capacity: int = 24:
	set(value):
		box_capacity = maxi(value, 1)
		_update_labels()
@export var current_units: int = 24:
	set(value):
		current_units = clampi(value, 0, maxi(box_capacity, 1))
		_update_labels()

@onready var label_front: Label3D = get_node_or_null("LabelFront")
@onready var label_back: Label3D = get_node_or_null("LabelBack")
@onready var label_left: Label3D = get_node_or_null("LabelLeft")
@onready var label_right: Label3D = get_node_or_null("LabelRight")
@onready var interactable: BoxInteractable = get_node_or_null("BoxInteractable")


func _ready() -> void:
	if not product_name.is_empty():
		add_to_group("product_box")
	if current_units <= 0:
		current_units = box_capacity
	_update_labels()
	_update_interactable()


func _update_interactable() -> void:
	if Engine.is_editor_hint():
		return
	if interactable:
		interactable.process_mode = Node.PROCESS_MODE_INHERIT if not product_name.is_empty() else Node.PROCESS_MODE_DISABLED


func _update_labels() -> void:
	var labels: Array[Label3D] = [
		get_node_or_null("LabelFront") as Label3D,
		get_node_or_null("LabelBack") as Label3D,
		get_node_or_null("LabelLeft") as Label3D,
		get_node_or_null("LabelRight") as Label3D,
	]
	var has_text: bool = not product_name.is_empty()
	for lbl: Label3D in labels:
		if lbl:
			lbl.text = product_name
			lbl.visible = has_text
