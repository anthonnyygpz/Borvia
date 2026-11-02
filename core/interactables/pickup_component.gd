@tool
class_name PickupComponent
extends InteractionComponent

@export var product_name: String = ""


func execute(_target: Node, _player: Node3D) -> void:
	if product_name.is_empty():
		return
	if OrderManager.instance:
		OrderManager.instance.collect_product(product_name)
