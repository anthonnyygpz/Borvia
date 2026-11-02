class_name ProductOverlay
extends Control

var _camera: Camera3D
var _markers: Dictionary[Node3D, PanelContainer] = {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	if OrderManager.instance:
		_connect_order_manager()
	else:
		get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is OrderManager:
		_connect_order_manager()
		get_tree().node_added.disconnect(_on_node_added)


func _connect_order_manager() -> void:
	if OrderManager.instance:
		if not OrderManager.instance.order_started.is_connected(_on_order_started):
			OrderManager.instance.order_started.connect(_on_order_started)
		if not OrderManager.instance.product_collected.is_connected(_on_product_collected):
			OrderManager.instance.product_collected.connect(_on_product_collected)
		if not OrderManager.instance.order_completed.is_connected(_on_order_completed):
			OrderManager.instance.order_completed.connect(_on_order_completed)


func _on_order_started(_order: Dictionary[String, int]) -> void:
	_refresh_markers()


func _on_product_collected(_product_name: String, _current: int, _required: int) -> void:
	_refresh_markers()


func _on_order_completed() -> void:
	_clear_markers()


func _clear_markers() -> void:
	for marker: PanelContainer in _markers.values():
		marker.queue_free()
	_markers.clear()


func _refresh_markers() -> void:
	if not OrderManager.instance or not OrderManager.instance.is_order_active:
		_clear_markers()
		return

	var sources: Array[Node] = get_tree().get_nodes_in_group("product_source")
	var valid_sources: Array[Node3D] = []

	for node: Node in sources:
		var source: ProductSource = node as ProductSource
		if not source:
			continue
		if OrderManager.instance.is_product_needed(source.product_name):
			valid_sources.append(source)
			if not _markers.has(source):
				_markers[source] = _create_marker(source.product_name)

	var to_remove: Array[Node3D] = []
	for source: Node3D in _markers:
		if not valid_sources.has(source):
			_markers[source].queue_free()
			to_remove.append(source)
	for source: Node3D in to_remove:
		_markers.erase(source)


func _create_marker(product_name: String) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE

	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.85)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.3, 0.7, 0.9, 0.9)
	panel.add_theme_stylebox_override("panel", style)

	var label: Label = Label.new()
	label.name = "Label"
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.text = "● " + product_name
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 2)
	panel.add_child(label)

	add_child(panel)
	return panel


func _process(_delta: float) -> void:
	if _markers.is_empty():
		return

	if not _camera or not is_instance_valid(_camera) or not _camera.is_current():
		_camera = get_viewport().get_camera_3d()
		if not _camera:
			return

	var cam_pos: Vector3 = _camera.global_position

	for source: Node3D in _markers:
		if not is_instance_valid(source):
			continue

		var marker: PanelContainer = _markers[source]
		var world_pos: Vector3 = source.global_position

		if _camera.is_position_behind(world_pos):
			marker.visible = false
			continue

		var dist: float = cam_pos.distance_to(world_pos)
		var screen_pos: Vector2 = _camera.unproject_position(world_pos)
		var viewport_size: Vector2 = get_viewport_rect().size
		var half_size: Vector2 = marker.size * 0.5

		screen_pos.x = clampf(screen_pos.x, half_size.x + 16.0, viewport_size.x - half_size.x - 16.0)
		screen_pos.y = clampf(screen_pos.y, half_size.y + 16.0, viewport_size.y - half_size.y - 16.0)

		marker.visible = true
		marker.position = screen_pos - half_size

		var label: Label = marker.get_node_or_null("Label") as Label
		var source_item: ProductSource = source as ProductSource
		if label and source_item:
			label.text = "◆ %s  %.1fm" % [source_item.product_name, dist]
