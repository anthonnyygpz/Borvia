class_name OrderManager
extends Node

static var instance: OrderManager

signal order_started(order: Dictionary[String, int])
signal product_collected(product_name: String, current_count: int, required_count: int)
signal order_completed
signal order_delivered

var current_order: Dictionary[String, int] = {}
var collected_counts: Dictionary[String, int] = {}
var is_order_active: bool = false


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func start_order(order: Dictionary[String, int]) -> void:
	current_order = order.duplicate()
	collected_counts.clear()
	for product: String in current_order:
		collected_counts[product] = 0
	is_order_active = true
	order_started.emit(current_order)


func clear_order() -> void:
	current_order.clear()
	collected_counts.clear()
	is_order_active = false
	order_delivered.emit()


func collect_product(product_name: String) -> bool:
	if not is_order_active or not current_order.has(product_name):
		return false

	var required: int = current_order[product_name]
	var current: int = collected_counts.get(product_name, 0)
	if current >= required:
		return false

	current += 1
	collected_counts[product_name] = current
	product_collected.emit(product_name, current, required)

	if is_all_collected():
		order_completed.emit()

	return true


func is_all_collected() -> bool:
	if not is_order_active:
		return false
	for product: String in current_order:
		if collected_counts.get(product, 0) < current_order[product]:
			return false
	return true


func is_product_needed(product_name: String) -> bool:
	if not is_order_active or not current_order.has(product_name):
		return false
	return collected_counts.get(product_name, 0) < current_order[product_name]


func get_needed_products() -> Array[String]:
	var needed: Array[String] = []
	if not is_order_active:
		return needed
	for product: String in current_order:
		if collected_counts.get(product, 0) < current_order[product]:
			needed.append(product)
	return needed
