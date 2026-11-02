class_name OrderList
extends PanelContainer

@onready var container_products: VBoxContainer = %VBoxContainerProducts
@onready var audio_pickup: AudioStreamPlayer = get_node_or_null("AudioPickup")
@onready var audio_order_notification: AudioStreamPlayer = get_node_or_null("AudioOrderNotification")
@onready var audio_order_delivered: AudioStreamPlayer = get_node_or_null("AudioOrderDelivered")

var _labels: Dictionary[String, RichTextLabel] = {}


func _ready() -> void:
	hide()
	if OrderManager.instance:
		_connect_order_manager()
	else:
		get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is OrderManager:
		_connect_order_manager()
		get_tree().node_added.disconnect(_on_node_added)


func _connect_order_manager() -> void:
	if OrderManager.instance and not OrderManager.instance.product_collected.is_connected(_on_product_collected):
		OrderManager.instance.product_collected.connect(_on_product_collected)
		OrderManager.instance.order_started.connect(show_order)
		OrderManager.instance.order_completed.connect(_on_order_completed)


func show_order(order: Dictionary[String, int]) -> void:
	_clear_products()
	for product: String in order:
		var label: RichTextLabel = _create_product_label(product, order[product])
		_labels[product] = label
		container_products.add_child(label)
	show()
	if audio_order_notification:
		audio_order_notification.play()


func hide_order() -> void:
	if visible and audio_order_delivered:
		audio_order_delivered.play()
	hide()
	_clear_products()


func _clear_products() -> void:
	_labels.clear()
	for child: Node in container_products.get_children():
		child.queue_free()


func _create_product_label(product: String, quantity: int) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = "%dx  %s" % [quantity, product]
	return label


func _on_product_collected(product_name: String, current_count: int, required_count: int) -> void:
	if not _labels.has(product_name):
		return

	if audio_pickup:
		audio_pickup.play()

	var label: RichTextLabel = _labels[product_name]
	if current_count >= required_count:
		label.text = "[color=#7f889b][s]%dx  %s[/s][/color]  [color=#55dd77]✔[/color]" % [required_count, product_name]
	else:
		label.text = "[color=#f2b84b](%d/%d)[/color]  %s" % [current_count, required_count, product_name]


func _on_order_completed() -> void:
	var label_done: RichTextLabel = RichTextLabel.new()
	label_done.bbcode_enabled = true
	label_done.fit_content = true
	label_done.scroll_active = false
	label_done.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_done.text = "\n[color=#55dd77][b]¡Pedido completo![/b][/color]\nLlévalo a la puerta."
	container_products.add_child(label_done)
