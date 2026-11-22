class_name PosTerminal
extends StaticBody3D

signal anomalous_order_violated

const ANOMALOUS_ITEMS: Array[String] = [
	"CARNE CRUDA",
	"NO LO MIRES",
	"SAL DE AHÍ",
	"NO ES HUMANO",
]

@onready var interactable: Interactable = $Interactable
@onready var screen_viewport: SubViewport = $ScreenViewport
@onready var display_quad: MeshInstance3D = $ScreenPivot/DisplayQuad
@onready var scanner_laser: MeshInstance3D = $ScannerBase/ScannerLaser
@onready var scanner_light: OmniLight3D = $ScannerBase/ScannerLight
@onready var audio_beep: AudioStreamPlayer3D = $AudioBeep

@onready var label_status: Label = $ScreenViewport/ScreenUI/Margin/VBox/Header/LabelStatus
@onready var items_box: VBoxContainer = $ScreenViewport/ScreenUI/Margin/VBox/ItemsBox
@onready var label_empty: Label = $ScreenViewport/ScreenUI/Margin/VBox/ItemsBox/LabelEmpty
@onready var label_total: Label = $ScreenViewport/ScreenUI/Margin/VBox/TotalBar/HBoxTotal/LabelTotalValue

var is_anomalous_order: bool = false
var _laser_mat: StandardMaterial3D = null
var _flash_tween: Tween = null


func set_anomalous(active: bool) -> void:
	is_anomalous_order = active
	_refresh_screen()
	_refresh_prompt()


func _ready() -> void:
	if display_quad and screen_viewport:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = screen_viewport.get_texture()
		display_quad.material_override = mat

	if scanner_laser and scanner_laser.material_override is StandardMaterial3D:
		_laser_mat = (scanner_laser.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		scanner_laser.material_override = _laser_mat

	if interactable:
		interactable.interaction_executed.connect(_on_interacted)

	if OrderManager.instance:
		_connect_order_manager()
	else:
		get_tree().node_added.connect(_on_node_added)

	_refresh_screen()
	_refresh_prompt()


func _on_node_added(node: Node) -> void:
	if node is OrderManager:
		_connect_order_manager()
		get_tree().node_added.disconnect(_on_node_added)


func _connect_order_manager() -> void:
	var om: OrderManager = OrderManager.instance
	if not om or om.order_started.is_connected(_on_order_changed):
		return
	om.order_started.connect(_on_order_changed)
	om.product_collected.connect(_on_product_collected)
	om.product_scanned.connect(_on_product_scanned)
	om.all_products_scanned.connect(_on_all_scanned)
	om.payment_collected.connect(_on_payment_collected)
	om.order_delivered.connect(_on_order_delivered)


func _on_order_changed(_order: Dictionary) -> void:
	_refresh_screen()
	_refresh_prompt()


func _on_product_collected(_p: String, _c: int, _r: int) -> void:
	_refresh_prompt()


func _on_product_scanned(_p: String, _s: int, _r: int, _price: int, _total: int) -> void:
	_refresh_screen()
	_refresh_prompt()


func _on_all_scanned(_total: int) -> void:
	_refresh_screen()
	_refresh_prompt()


func _on_payment_collected(_amount: int) -> void:
	_refresh_screen()
	_refresh_prompt()


func _on_order_delivered() -> void:
	if is_anomalous_order:
		is_anomalous_order = false
		anomalous_order_violated.emit()
	_refresh_screen()
	_refresh_prompt()


func _on_interacted(_player: Node3D) -> void:
	if not OrderManager.instance:
		return
	var result: Dictionary = OrderManager.instance.scan_next_product()
	if result.is_empty():
		return
	_play_scan_feedback()


func _play_scan_feedback() -> void:
	if audio_beep and audio_beep.stream:
		audio_beep.pitch_scale = randf_range(0.42, 0.56) if is_anomalous_order else randf_range(0.98, 1.03)
		audio_beep.play()

	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween().set_parallel(true)
	if scanner_light:
		scanner_light.light_energy = 2.4
		_flash_tween.tween_property(scanner_light, "light_energy", 0.25, 0.22)
	if _laser_mat:
		_laser_mat.emission_energy_multiplier = 6.0
		_flash_tween.tween_property(_laser_mat, "emission_energy_multiplier", 1.8, 0.22)


func _refresh_prompt() -> void:
	if not interactable:
		return
	var om: OrderManager = OrderManager.instance
	if not om or not om.is_order_active:
		interactable.action_enabled = false
		interactable.prompt_message = "Caja registradora (Sin pedido)"
		return

	var pending_scan: int = om.get_unscanned_count()
	if pending_scan > 0:
		interactable.action_enabled = true
		var next_name: String = om.get_next_unscanned_product()
		interactable.prompt_message = "Escanear %s (%d)" % [next_name, pending_scan]
	elif om.is_all_scanned():
		interactable.action_enabled = false
		if om.is_paid:
			interactable.prompt_message = "Pagado — Entregar en ventanilla"
		else:
			interactable.prompt_message = "Total $%d — Cobrar en ventanilla" % om.get_scanned_total()
	else:
		interactable.action_enabled = false
		interactable.prompt_message = "Recoge los productos primero"


func _refresh_screen() -> void:
	if not items_box or not label_total or not label_status:
		return

	for child: Node in items_box.get_children():
		if child != label_empty:
			child.queue_free()

	var om: OrderManager = OrderManager.instance
	if not om or not om.is_order_active:
		if label_empty:
			label_empty.text = "Esperando cliente..."
			label_empty.visible = true
		label_total.text = "$0.00"
		label_status.text = "EN ESPERA"
		label_status.add_theme_color_override("font_color", Color(0.62, 0.68, 0.66))
		return

	var has_scanned: bool = false
	var row_idx: int = 0
	for product: String in om.scanned_counts:
		var count: int = om.scanned_counts[product]
		if count <= 0:
			continue
		has_scanned = true
		var unit_price: int = om.get_product_price(product)
		var subtotal: int = count * unit_price
		if is_anomalous_order:
			var fake_name: String = ANOMALOUS_ITEMS[row_idx % ANOMALOUS_ITEMS.size()]
			items_box.add_child(_make_screen_row(fake_name, count, 666, true))
		else:
			items_box.add_child(_make_screen_row(product, count, subtotal, false))
		row_idx += 1

	if is_anomalous_order and not has_scanned:
		items_box.add_child(_make_screen_row("ERROR // NO ES HUMANO", 1, 666, true))
		has_scanned = true

	if label_empty:
		label_empty.visible = not has_scanned
		if not has_scanned:
			label_empty.text = "Pasa los productos por el escáner..."

	if is_anomalous_order:
		label_total.text = "$666.00"
		label_status.text = "NO ES UN CLIENTE"
		label_status.add_theme_color_override("font_color", Color(0.98, 0.14, 0.14))
		return

	label_total.text = "$%d.00" % om.get_scanned_total()

	if om.is_paid:
		label_status.text = "PAGADO"
		label_status.add_theme_color_override("font_color", Color(0.45, 0.95, 0.58))
	elif om.is_all_scanned():
		label_status.text = "COBRAR EN VENTANILLA"
		label_status.add_theme_color_override("font_color", Color(0.45, 0.95, 0.58))
	else:
		label_status.text = "ESCANEANDO"
		label_status.add_theme_color_override("font_color", Color(0.95, 0.74, 0.34))


func _make_screen_row(product: String, count: int, subtotal: int, anomalous: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	var lbl_name := Label.new()
	lbl_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_name.text = "%dx  %s" % [count, product]
	lbl_name.add_theme_font_size_override("font_size", 22)
	lbl_name.add_theme_color_override(
		"font_color",
		Color(0.98, 0.22, 0.22) if anomalous else Color(0.88, 0.94, 0.9)
	)
	row.add_child(lbl_name)

	var lbl_price := Label.new()
	lbl_price.text = "$%d" % subtotal
	lbl_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_price.add_theme_font_size_override("font_size", 22)
	lbl_price.add_theme_color_override(
		"font_color",
		Color(0.98, 0.16, 0.16) if anomalous else Color(0.55, 0.92, 0.65)
	)
	row.add_child(lbl_price)
	return row
