class_name OrderCatalog
extends Resource

@export var products: Array[String] = []
@export_range(1, 10) var min_products: int = 2
@export_range(1, 10) var max_products: int = 4
@export_range(1, 10) var max_quantity: int = 3


func generate_order() -> Dictionary[String, int]:
	var order: Dictionary[String, int] = {}
	var shuffled_products: Array[String] = products.duplicate()
	shuffled_products.shuffle()

	var product_count: int = mini(randi_range(min_products, max_products), shuffled_products.size())
	for product: String in shuffled_products.slice(0, product_count):
		order[product] = randi_range(1, max_quantity)
	return order
