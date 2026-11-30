@tool
class_name Fridge
extends Node3D

const SHELF_COUNT := 3
const SHELF_CENTER_X := 0.4985947
const SHELF_CENTER_Z := -0.4905167
const SHELF_LOCAL_CENTER_OFFSET := Vector3(-0.4460053, 0.0, -0.4516167)
const SHELF_HALF_THICKNESS := 0.0085
const MIN_SHELF_Y := 0.36
const MAX_SHELF_Y := 1.50
const MIN_SHELF_GAP := 0.15
const MAX_SHELF_GAP := 0.70
const DOOR_TOP_Y := 1.74
const LEVEL_CLEARANCE_TOP := 0.015
const PRODUCT_SLOT_CENTER_Z := -0.70
const PRODUCT_SLOT_SIZE := Vector2(0.80, 0.42)
const SECTION_POS_Z := -1.22
const MAKER_WIDTH := 0.84
const MAKER_DEPTH := 0.42
const BASE_VISIBILITY_DISTANCE := 15.0

@export_group("Shelves")
@export_range(0.36, 1.50, 0.005) var first_shelf_height: float = 0.52:
	set(value):
		var next: float = clampf(value, MIN_SHELF_Y, MAX_SHELF_Y)
		if is_equal_approx(first_shelf_height, next):
			return
		first_shelf_height = next
		_request_rebuild()

@export_range(0.15, 0.70, 0.005) var shelf_spacing: float = 0.38:
	set(value):
		var next: float = clampf(value, MIN_SHELF_GAP, MAX_SHELF_GAP)
		if is_equal_approx(shelf_spacing, next):
			return
		shelf_spacing = next
		_syncing_spacing = true
		gap_shelf_1_to_2 = next
		gap_shelf_2_to_3 = next
		_syncing_spacing = false
		notify_property_list_changed()
		_request_rebuild()

@export_range(0.15, 0.70, 0.005) var gap_shelf_1_to_2: float = 0.38:
	set(value):
		var next: float = clampf(value, MIN_SHELF_GAP, MAX_SHELF_GAP)
		if is_equal_approx(gap_shelf_1_to_2, next):
			return
		gap_shelf_1_to_2 = next
		if not _syncing_spacing:
			_request_rebuild()

@export_range(0.15, 0.70, 0.005) var gap_shelf_2_to_3: float = 0.38:
	set(value):
		var next: float = clampf(value, MIN_SHELF_GAP, MAX_SHELF_GAP)
		if is_equal_approx(gap_shelf_2_to_3, next):
			return
		gap_shelf_2_to_3 = next
		if not _syncing_spacing:
			_request_rebuild()

@export var shelf_scale: Vector3 = Vector3.ONE:
	set(value):
		var next := Vector3(
			clampf(value.x, 0.2, 2.0),
			clampf(value.y, 0.2, 3.0),
			clampf(value.z, 0.2, 2.0)
		)
		if shelf_scale.is_equal_approx(next):
			return
		shelf_scale = next
		_request_rebuild()

@export_group("Products")
@export var shelf_1_product: GondolaProduct:
	set(value):
		if shelf_1_product == value:
			return
		shelf_1_product = value
		_request_rebuild()

@export var shelf_2_product: GondolaProduct:
	set(value):
		if shelf_2_product == value:
			return
		shelf_2_product = value
		_request_rebuild()

@export var shelf_3_product: GondolaProduct:
	set(value):
		if shelf_3_product == value:
			return
		shelf_3_product = value
		_request_rebuild()

@export var section_scene: PackedScene:
	set(value):
		if section_scene == value:
			return
		section_scene = value
		_request_rebuild()

@export_range(0.0, 1.0, 0.05) var initial_stock_ratio: float = 1.0:
	set(value):
		var next: float = clampf(value, 0.0, 1.0)
		if is_equal_approx(initial_stock_ratio, next):
			return
		initial_stock_ratio = next
		_request_rebuild()

@export var allow_free_pickup: bool = false:
	set(value):
		if allow_free_pickup == value:
			return
		allow_free_pickup = value
		_request_rebuild()

@export var layout_seed: int = 0:
	set(value):
		if layout_seed == value:
			return
		layout_seed = value
		_request_rebuild()

@export_group("Door")
@export_range(30.0, 130.0, 1.0) var door_open_angle: float = 90.0:
	set(value):
		var next: float = clampf(value, 30.0, 130.0)
		if is_equal_approx(door_open_angle, next):
			return
		door_open_angle = next
		_configure_door_components()

@export_range(0.1, 2.0, 0.05) var door_open_duration: float = 0.5:
	set(value):
		var next: float = clampf(value, 0.1, 2.0)
		if is_equal_approx(door_open_duration, next):
			return
		door_open_duration = next
		_configure_door_components()

@export var sound_open: AudioStream:
	set(value):
		if sound_open == value:
			return
		sound_open = value
		_configure_door_components()

@export var sound_close: AudioStream:
	set(value):
		if sound_close == value:
			return
		sound_close = value
		_configure_door_components()

var _generated: Node3D
var _queued_frame: int = -1
var _syncing_spacing: bool = false
var _was_open: bool = false
var _cached_rotate_comp: RotateComponent = null
var _cached_interactable_door: Interactable = null
var _applied_shelf_heights: PackedFloat32Array = PackedFloat32Array()
var _bound_products: Array[GondolaProduct] = []
var _product_sections: Array[ShelfSection] = []
var _product_collision_shapes: Array[CollisionShape3D] = []


func _ready() -> void:
	_configure_door_components()
	_rebuild()
	if not Engine.is_editor_hint():
		_was_open = _is_door_open()
		_apply_door_state(_was_open)


func _enter_tree() -> void:
	_request_rebuild()


func _exit_tree() -> void:
	_queued_frame = -1
	_unbind_products()
	_clear_generated()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_poll_editor_shelf_drag()
		return
	var is_open: bool = _is_door_open()
	if is_open != _was_open:
		_was_open = is_open
		_apply_door_state(is_open)


func is_door_open() -> bool:
	return _is_door_open()


func _is_door_open() -> bool:
	if Engine.is_editor_hint():
		return false
	if _cached_rotate_comp == null:
		_cached_rotate_comp = get_node_or_null("Interactable/RotateComponent") as RotateComponent
	return _cached_rotate_comp != null and _cached_rotate_comp.is_rotated


func _configure_door_components() -> void:
	if not is_inside_tree():
		return
	var rotate_comp: RotateComponent = get_node_or_null("Interactable/RotateComponent") as RotateComponent
	if rotate_comp != null:
		rotate_comp.rotation_target = Vector3(0.0, door_open_angle, 0.0)
		rotate_comp.duration = door_open_duration
		rotate_comp.relative = true
	var sound_comp: SoundComponent = get_node_or_null("Interactable/SoundComponent") as SoundComponent
	if sound_comp != null:
		if sound_open != null:
			sound_comp.sound = sound_open
		if sound_close != null:
			sound_comp.sound_return = sound_close
		sound_comp.toggle = true


func _apply_door_state(is_open: bool) -> void:
	if Engine.is_editor_hint():
		return
	if _cached_interactable_door == null:
		_cached_interactable_door = get_node_or_null("Interactable") as Interactable
	if _cached_interactable_door != null:
		_cached_interactable_door.prompt_message = "Cerrar refrigerador" if is_open else "Abrir refrigerador"
		if _cached_interactable_door.player_looking:
			_cached_interactable_door._update_prompt()
	for section: ShelfSection in _product_sections:
		if is_instance_valid(section):
			section.interaction_enabled = is_open
	for shape: CollisionShape3D in _product_collision_shapes:
		if is_instance_valid(shape):
			shape.set_deferred("disabled", not is_open)


func _request_rebuild() -> void:
	if not is_inside_tree():
		return
	var frame: int = Engine.get_process_frames()
	if _queued_frame == frame:
		return
	_queued_frame = frame
	_rebuild.call_deferred()


func _rebuild() -> void:
	_queued_frame = -1
	if not is_inside_tree():
		return
	_update_shelves()
	_reset_generated()
	_bind_products()
	_build_products()
	_apply_door_state(_is_door_open())


func _shelf_heights() -> PackedFloat32Array:
	var h1: float = first_shelf_height
	var h2: float = h1 + gap_shelf_1_to_2
	var h3: float = h2 + gap_shelf_2_to_3
	return PackedFloat32Array([h1, h2, h3])


func _update_shelves() -> void:
	var heights: PackedFloat32Array = _shelf_heights()
	_applied_shelf_heights = heights
	var shelf_names: Array[String] = [
		"Shelves/ShelfFridge1",
		"Shelves/ShelfFridge2",
		"Shelves/ShelfFridge3",
	]
	var pos_x: float = SHELF_CENTER_X - SHELF_LOCAL_CENTER_OFFSET.x * shelf_scale.x
	var pos_z: float = SHELF_CENTER_Z - SHELF_LOCAL_CENTER_OFFSET.z * shelf_scale.z
	for index: int in SHELF_COUNT:
		var shelf_node: Node3D = get_node_or_null(shelf_names[index]) as Node3D
		if shelf_node == null:
			continue
		shelf_node.position = Vector3(pos_x, heights[index], pos_z)
		shelf_node.scale = shelf_scale


func _poll_editor_shelf_drag() -> void:
	if _queued_frame != -1 or _applied_shelf_heights.size() != SHELF_COUNT:
		return
	var s1: Node3D = get_node_or_null("Shelves/ShelfFridge1") as Node3D
	var s2: Node3D = get_node_or_null("Shelves/ShelfFridge2") as Node3D
	var s3: Node3D = get_node_or_null("Shelves/ShelfFridge3") as Node3D
	if s1 == null or s2 == null or s3 == null:
		return
	if (
		is_equal_approx(s1.position.y, _applied_shelf_heights[0])
		and is_equal_approx(s2.position.y, _applied_shelf_heights[1])
		and is_equal_approx(s3.position.y, _applied_shelf_heights[2])
	):
		return
	var y1: float = clampf(s1.position.y, MIN_SHELF_Y, MAX_SHELF_Y)
	var y2: float = clampf(s2.position.y, y1 + MIN_SHELF_GAP, y1 + MAX_SHELF_GAP)
	var y3: float = clampf(s3.position.y, y2 + MIN_SHELF_GAP, y2 + MAX_SHELF_GAP)
	_syncing_spacing = true
	first_shelf_height = y1
	gap_shelf_1_to_2 = y2 - y1
	gap_shelf_2_to_3 = y3 - y2
	_syncing_spacing = false
	notify_property_list_changed()
	_request_rebuild()


func _bind_products() -> void:
	_unbind_products()
	for index: int in SHELF_COUNT:
		var product: GondolaProduct = _product_for_shelf(index)
		if product != null and not product.changed.is_connected(_request_rebuild):
			product.changed.connect(_request_rebuild)
			_bound_products.append(product)


func _unbind_products() -> void:
	for product: GondolaProduct in _bound_products:
		if product != null and product.changed.is_connected(_request_rebuild):
			product.changed.disconnect(_request_rebuild)
	_bound_products.clear()


func _product_for_shelf(shelf_index: int) -> GondolaProduct:
	match shelf_index:
		0:
			return shelf_1_product
		1:
			return shelf_2_product
		2:
			return shelf_3_product
		_:
			return null


func _reset_generated() -> void:
	_clear_generated()
	_generated = Node3D.new()
	_generated.name = "Generated"
	_generated.set_meta(&"generated_fridge", true)
	add_child(_generated, false, Node.INTERNAL_MODE_BACK)


func _clear_generated() -> void:
	_product_sections.clear()
	_product_collision_shapes.clear()
	var stale: Array[Node] = []
	for child: Node in get_children(true):
		if child.has_meta(&"generated_fridge"):
			stale.append(child)
	for child: Node in stale:
		remove_child(child)
		child.free()
	_generated = null


func _build_products() -> void:
	var heights: PackedFloat32Array = _shelf_heights()
	var fillers: Dictionary[GondolaProduct, ShelfFiller] = {}
	var section_specs: Array[Dictionary] = []
	var slot_size := Vector2(
		PRODUCT_SLOT_SIZE.x * shelf_scale.x,
		PRODUCT_SLOT_SIZE.y * shelf_scale.z
	)
	var slot_basis := Basis(Vector3.UP, PI)

	for level: int in SHELF_COUNT:
		var product: GondolaProduct = _product_for_shelf(level)
		if product == null or product.mesh == null or not product.is_enabled_on_level(level):
			continue
		var filler: ShelfFiller = _get_or_create_filler(fillers, product)
		var surface_y: float = heights[level] + SHELF_HALF_THICKNESS * shelf_scale.y
		var slot_transform := Transform3D(
			slot_basis,
			Vector3(SHELF_CENTER_X, 0.0, PRODUCT_SLOT_CENTER_Z)
		)
		var bay_index: int = filler.add_custom_slot(
			slot_transform,
			slot_size,
			PackedFloat32Array([surface_y]),
			level + 1
		)
		if Engine.is_editor_hint() or product.product_name.is_empty() or section_scene == null:
			continue
		section_specs.append({
			"product": product,
			"filler": filler,
			"level": level,
			"bay_index": bay_index,
		})

	for filler: ShelfFiller in fillers.values():
		filler.end_batch()

	for spec: Dictionary in section_specs:
		_create_section(spec, heights)


func _get_or_create_filler(
	fillers: Dictionary[GondolaProduct, ShelfFiller],
	product: GondolaProduct,
) -> ShelfFiller:
	if fillers.has(product):
		return fillers[product]
	var filler := ShelfFiller.new()
	filler.name = "Filler" + _token(product.product_name) + "%02d" % (fillers.size() + 1)
	filler.visibility_distance = BASE_VISIBILITY_DISTANCE
	filler.jitter_seed = layout_seed
	filler.begin_batch()
	filler.apply_product(product)
	_generated.add_child(filler)
	fillers[product] = filler
	return filler


func _create_section(spec: Dictionary, heights: PackedFloat32Array) -> void:
	var product: GondolaProduct = spec["product"]
	var filler: ShelfFiller = spec["filler"]
	var level: int = spec["level"]
	var bay_index: int = spec["bay_index"]

	var node: Node = section_scene.instantiate()
	var section: ShelfSection = node as ShelfSection
	if section == null:
		node.free()
		return

	section.name = "SectionShelf%d%s" % [level + 1, _token(product.product_name)]
	section.product_name = product.product_name
	section.shelf_filler = filler
	section.bay_index = bay_index
	section.allow_free_pickup = allow_free_pickup
	section.interaction_enabled = _is_door_open()

	if not Engine.is_editor_hint() and filler != null:
		var bay_total: int = filler.get_bay_instance_count(bay_index)
		if bay_total > 0:
			section.max_stock = bay_total
			section.current_stock = clampi(
				int(round(float(bay_total) * initial_stock_ratio)),
				0,
				bay_total
			)

	var bottom_y: float = heights[level]
	var top_y: float = (
		heights[level + 1] - LEVEL_CLEARANCE_TOP
		if level + 1 < SHELF_COUNT
		else maxf(heights[level] + gap_shelf_2_to_3, DOOR_TOP_Y)
	)
	var center_y: float = (bottom_y + top_y) * 0.5
	var span_y: float = maxf(top_y - bottom_y, 0.12)

	section.position = Vector3(SHELF_CENTER_X, center_y, SECTION_POS_Z)
	section.rotation.y = PI

	var area_collision: CollisionShape3D = section.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if area_collision != null:
		_product_collision_shapes.append(area_collision)

	var maker: Node3D = section.get_node_or_null("InteractMaker") as Node3D
	if maker != null:
		var maker_collision: CollisionShape3D = maker.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if maker_collision != null:
			var fitted_box := BoxShape3D.new()
			fitted_box.size = Vector3(
				MAKER_WIDTH * shelf_scale.x,
				span_y,
				MAKER_DEPTH * shelf_scale.z
			)
			maker_collision.shape = fitted_box
			_product_collision_shapes.append(maker_collision)

	_product_sections.append(section)
	_generated.add_child(section)


func _token(source: String) -> String:
	var result := ""
	var capitalize_next := true
	for index: int in source.length():
		var ch: String = source[index]
		var is_alnum: bool = (
			(ch >= "a" and ch <= "z")
			or (ch >= "A" and ch <= "Z")
			or (ch >= "0" and ch <= "9")
		)
		if is_alnum:
			result += ch.to_upper() if capitalize_next else ch
			capitalize_next = false
		else:
			capitalize_next = true
	return "Product" if result.is_empty() else result
