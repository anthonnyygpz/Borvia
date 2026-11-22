class_name OrderManager
extends Node

static var instance: OrderManager

const PRODUCT_PRICES: Dictionary[String, int] = {
	"Coca-Cola 600 ml": 22,
	"Sabritas": 24,
	"Cheetos Flamming": 24,
	"Croquetas": 38,
	"Café": 26,
}
const DEFAULT_PRODUCT_PRICE: int = 20

signal order_started(order: Dictionary[String, int])
signal product_collected(product_name: String, current_count: int, required_count: int)
signal product_scanned(product_name: String, scanned_count: int, required_count: int, item_price: int, running_total: int)
signal all_products_scanned(total_amount: int)
signal payment_collected(amount: int)
signal order_completed
signal order_delivered

var current_order: Dictionary[String, int] = {}
var collected_counts: Dictionary[String, int] = {}
var scanned_counts: Dictionary[String, int] = {}
var is_order_active: bool = false
var is_paid: bool = false
var total_money: int = 0


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func start_order(order: Dictionary[String, int]) -> void:
	current_order = order.duplicate()
	collected_counts.clear()
	scanned_counts.clear()
	for product: String in current_order:
		collected_counts[product] = 0
		scanned_counts[product] = 0
	is_order_active = true
	is_paid = false
	order_started.emit(current_order)


func clear_order() -> void:
	current_order.clear()
	collected_counts.clear()
	scanned_counts.clear()
	is_order_active = false
	is_paid = false
	order_delivered.emit()


func get_product_price(product_name: String) -> int:
	return PRODUCT_PRICES.get(product_name, DEFAULT_PRODUCT_PRICE)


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


func get_unscanned_count() -> int:
	if not is_order_active:
		return 0
	var pending: int = 0
	for product: String in current_order:
		var collected: int = collected_counts.get(product, 0)
		var scanned: int = scanned_counts.get(product, 0)
		if collected > scanned:
			pending += collected - scanned
	return pending


func get_next_unscanned_product() -> String:
	if not is_order_active:
		return ""
	for product: String in current_order:
		if collected_counts.get(product, 0) > scanned_counts.get(product, 0):
			return product
	return ""


func scan_next_product() -> Dictionary:
	var product_name: String = get_next_unscanned_product()
	if product_name.is_empty():
		return {}

	var next_scanned: int = scanned_counts.get(product_name, 0) + 1
	scanned_counts[product_name] = next_scanned
	var required: int = current_order[product_name]
	var price: int = get_product_price(product_name)
	var running_total: int = get_scanned_total()

	product_scanned.emit(product_name, next_scanned, required, price, running_total)
	if is_all_scanned():
		all_products_scanned.emit(running_total)

	return {
		"product": product_name,
		"scanned": next_scanned,
		"required": required,
		"price": price,
		"total": running_total,
	}


func get_scanned_total() -> int:
	var total: int = 0
	for product: String in scanned_counts:
		total += scanned_counts[product] * get_product_price(product)
	return total


func get_order_total() -> int:
	var total: int = 0
	for product: String in current_order:
		total += current_order[product] * get_product_price(product)
	return total


func collect_payment() -> int:
	if not is_order_active or not is_all_scanned() or is_paid:
		return 0
	var amount: int = get_scanned_total()
	is_paid = true
	total_money += amount
	payment_collected.emit(amount)
	return amount


func is_all_collected() -> bool:
	if not is_order_active:
		return false
	for product: String in current_order:
		if collected_counts.get(product, 0) < current_order[product]:
			return false
	return true


func is_all_scanned() -> bool:
	if not is_order_active:
		return false
	for product: String in current_order:
		if scanned_counts.get(product, 0) < current_order[product]:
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
