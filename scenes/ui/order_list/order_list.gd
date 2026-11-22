class_name OrderList
extends PanelContainer

const COLOR_PENDING: Color = Color(0.93, 0.91, 0.87, 0.95)
const COLOR_PARTIAL: Color = Color(0.95, 0.76, 0.38, 0.98)
const COLOR_DONE: Color = Color(0.48, 0.82, 0.58, 0.95)
const COLOR_DONE_TEXT: Color = Color(0.55, 0.56, 0.54, 0.72)
const COLOR_MUTED: Color = Color(0.74, 0.72, 0.68, 0.85)

@export var item_font: Font

@onready var container_products: VBoxContainer = %VBoxContainerProducts
@onready var label_progress: Label = %LabelProgress
@onready var status_dot: Panel = %StatusDot
@onready var footer_panel: PanelContainer = %FooterPanel
@onready var label_footer: Label = %FooterPanel/LabelFooter
@onready var audio_pickup: AudioStreamPlayer = get_node_or_null("AudioPickup")
@onready var audio_order_notification: AudioStreamPlayer = get_node_or_null("AudioOrderNotification")
@onready var audio_order_delivered: AudioStreamPlayer = get_node_or_null("AudioOrderDelivered")

var _rows: Dictionary[String, Dictionary] = {}
var _order_required: Dictionary[String, int] = {}
var _order_collected: Dictionary[String, int] = {}
var _fade_tween: Tween = null


func _ready() -> void:
	hide()
	modulate.a = 0.0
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
		OrderManager.instance.all_products_scanned.connect(_on_all_products_scanned)
		OrderManager.instance.payment_collected.connect(_on_payment_collected)


func show_order(order: Dictionary[String, int]) -> void:
	_clear_products()
	_order_required = order.duplicate()
	_order_collected.clear()

	for product: String in order:
		_order_collected[product] = 0
		var row_data: Dictionary = _create_product_row(product, order[product])
		_rows[product] = row_data
		container_products.add_child(row_data["row"])

	if footer_panel:
		footer_panel.visible = false
	_update_header_progress(false)
	_animate_show()
	if audio_order_notification:
		audio_order_notification.play()


func hide_order() -> void:
	if visible and audio_order_delivered:
		audio_order_delivered.play()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_fade_tween.tween_callback(func() -> void:
		hide()
		_clear_products()
	)


func _animate_show() -> void:
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	modulate.a = 0.0
	show()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.26).set_ease(Tween.EASE_OUT)


func _clear_products() -> void:
	_rows.clear()
	_order_required.clear()
	_order_collected.clear()
	for child: Node in container_products.get_children():
		child.queue_free()


func _create_product_row(product: String, quantity: int) -> Dictionary:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)

	var bullet := Label.new()
	bullet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bullet.text = "◦"
	bullet.add_theme_font_size_override("font_size", 16)
	bullet.add_theme_color_override("font_color", COLOR_MUTED)
	if item_font:
		bullet.add_theme_font_override("font", item_font)
	row.add_child(bullet)

	var name_label := Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.text = product
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.add_theme_color_override("font_color", COLOR_PENDING)
	if item_font:
		name_label.add_theme_font_override("font", item_font)
	row.add_child(name_label)

	var count_label := Label.new()
	count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.text = "0/%d" % quantity
	count_label.add_theme_font_size_override("font_size", 17)
	count_label.add_theme_color_override("font_color", COLOR_MUTED)
	if item_font:
		count_label.add_theme_font_override("font", item_font)
	row.add_child(count_label)

	return {
		"row": row,
		"bullet": bullet,
		"name": name_label,
		"count": count_label,
	}


func _on_product_collected(product_name: String, current_count: int, required_count: int) -> void:
	if not _rows.has(product_name):
		return

	_order_collected[product_name] = current_count
	if audio_pickup:
		audio_pickup.play()

	var row_data: Dictionary = _rows[product_name]
	var bullet: Label = row_data["bullet"]
	var name_label: Label = row_data["name"]
	var count_label: Label = row_data["count"]
	var row: HBoxContainer = row_data["row"]

	if current_count >= required_count:
		bullet.text = "✓"
		bullet.add_theme_color_override("font_color", COLOR_DONE)
		name_label.add_theme_color_override("font_color", COLOR_DONE_TEXT)
		count_label.text = "%d/%d" % [required_count, required_count]
		count_label.add_theme_color_override("font_color", COLOR_DONE)
	else:
		bullet.text = "▪"
		bullet.add_theme_color_override("font_color", COLOR_PARTIAL)
		count_label.text = "%d/%d" % [current_count, required_count]
		count_label.add_theme_color_override("font_color", COLOR_PARTIAL)

	var pulse := create_tween()
	row.modulate = Color(1.25, 1.25, 1.25, 1.0)
	pulse.tween_property(row, "modulate", Color.WHITE, 0.25)

	_update_header_progress(false)


func _on_order_completed() -> void:
	if footer_panel:
		footer_panel.visible = true
	if label_footer:
		label_footer.text = "Pasar productos por el escáner"
		label_footer.add_theme_color_override("font_color", COLOR_PARTIAL)
	_update_header_progress(false)


func _on_all_products_scanned(total_amount: int) -> void:
	if footer_panel:
		footer_panel.visible = true
	if label_footer:
		label_footer.text = "Cobrar $%d en ventanilla" % total_amount
		label_footer.add_theme_color_override("font_color", COLOR_DONE)
	_update_header_progress(true)


func _on_payment_collected(_amount: int) -> void:
	if footer_panel:
		footer_panel.visible = true
	if label_footer:
		label_footer.text = "Pagado — Entregar en ventanilla"
		label_footer.add_theme_color_override("font_color", COLOR_DONE)
	if audio_order_delivered:
		audio_order_delivered.play()
	_update_header_progress(true)


func _update_header_progress(completed: bool) -> void:
	var total_req: int = 0
	var total_col: int = 0
	for product: String in _order_required:
		total_req += _order_required[product]
		total_col += mini(_order_collected.get(product, 0), _order_required[product])

	if label_progress:
		label_progress.text = "%d/%d" % [total_col, total_req]
		label_progress.add_theme_color_override("font_color", COLOR_DONE if completed else COLOR_MUTED)
	if status_dot:
		status_dot.modulate = COLOR_DONE if completed else COLOR_PARTIAL
