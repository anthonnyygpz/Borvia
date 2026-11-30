@tool
class_name StorageRack
extends StaticBody3D

enum DistributionMode {
	ALTERNATING,
	BY_SHELF_LEVEL,
	BY_COLUMN,
	RANDOM_SEEDED,
	MANUAL_SLOTS,
}

const SHELF_PLATFORM_HEIGHTS: Array[float] = [0.007, 0.672, 1.332]
const BOX_BOTTOM_LOCAL_OFFSET := 0.4045967
const DEFAULT_SHELF_SPAN_X := 1.08
const SEED_PRIME_X := 73856093
const SEED_PRIME_Y := 19349663
const SEED_PRIME_Z := 83492791

@export_group("Products & Distribution")
@export var distribution_mode: DistributionMode = DistributionMode.ALTERNATING:
	set(value):
		if distribution_mode == value:
			return
		distribution_mode = value
		_request_rebuild()

@export var catalog: Array[GondolaProduct] = []:
	set(value):
		catalog = value
		_request_rebuild()

@export var extra_products: PackedStringArray = PackedStringArray([
	"Coca-Cola 600 ml",
	"Pepsi 600 ml",
	"Agua Ciel",
	"Corona Extra",
	"Jugo Del Valle",
	"Leche Lala",
	"Powerade",
	"Cheetos Flamming",
	"Frijoles 1 kg",
	"Pan Bimbo",
	"Cereal",
	"Cloro",
	"Shampoo",
	"Detergente",
	"Arroz 1 kg",
	"Azúcar 1 kg",
	"Papel Higiénico",
	"Aceite 1 L",
	"Croquetas",
]):
	set(value):
		extra_products = value
		_request_rebuild()

@export var manual_slots: PackedStringArray = PackedStringArray():
	set(value):
		manual_slots = value
		_request_rebuild()

@export var layout_seed: int = 0:
	set(value):
		if layout_seed == value:
			return
		layout_seed = value
		_request_rebuild()

@export var auto_vary_by_position: bool = true:
	set(value):
		if auto_vary_by_position == value:
			return
		auto_vary_by_position = value
		_request_rebuild()

@export_group("Boxes & Layout")
@export var box_scene: PackedScene:
	set(value):
		if box_scene == value:
			return
		box_scene = value
		_request_rebuild()

@export_range(1, 5, 1) var columns_per_shelf: int = 3:
	set(value):
		var next: int = clampi(value, 1, 5)
		if columns_per_shelf == next:
			return
		columns_per_shelf = next
		_request_rebuild()

@export_range(0.25, 0.85, 0.01) var box_scale: float = 0.55:
	set(value):
		var next: float = clampf(value, 0.25, 0.85)
		if is_equal_approx(box_scale, next):
			return
		box_scale = next
		_request_rebuild()

@export_range(0.2, 1.6, 0.02) var shelf_span_x: float = DEFAULT_SHELF_SPAN_X:
	set(value):
		var next: float = clampf(value, 0.2, 1.6)
		if is_equal_approx(shelf_span_x, next):
			return
		shelf_span_x = next
		_request_rebuild()

@export_range(1, 64, 1) var box_capacity: int = 24:
	set(value):
		var next: int = clampi(value, 1, 64)
		if box_capacity == next:
			return
		box_capacity = next
		_request_rebuild()

@export_range(0.0, 15.0, 0.5) var yaw_jitter_degrees: float = 2.5:
	set(value):
		var next: float = clampf(value, 0.0, 15.0)
		if is_equal_approx(yaw_jitter_degrees, next):
			return
		yaw_jitter_degrees = next
		_request_rebuild()

var _generated: Node3D
var _queued_frame: int = -1
var _last_observed_position: Vector3 = Vector3.ZERO
var _bound_products: Array[GondolaProduct] = []


func _init() -> void:
	_on_script_reloaded.call_deferred()


func _ready() -> void:
	set_notify_transform(true)
	_last_observed_position = position
	_request_rebuild()


func _enter_tree() -> void:
	set_notify_transform(true)
	_last_observed_position = position
	_request_rebuild()


func _exit_tree() -> void:
	_queued_frame = -1
	_unbind_products()
	_clear_generated()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXTENSION_RELOADED:
		_on_script_reloaded.call_deferred()
	elif what == NOTIFICATION_TRANSFORM_CHANGED and auto_vary_by_position:
		if not position.is_equal_approx(_last_observed_position):
			_last_observed_position = position
			_request_rebuild()


func _on_script_reloaded() -> void:
	_queued_frame = -1
	if not is_inside_tree():
		return
	set_notify_transform(true)
	_last_observed_position = position
	_rebuild()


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
	set_notify_transform(true)
	_last_observed_position = position
	_reset_generated()
	_bind_products()
	_build_boxes()


func _bind_products() -> void:
	_unbind_products()
	for product: GondolaProduct in catalog:
		if product != null and not product.changed.is_connected(_request_rebuild):
			product.changed.connect(_request_rebuild)
			_bound_products.append(product)


func _unbind_products() -> void:
	for product: GondolaProduct in _bound_products:
		if product != null and product.changed.is_connected(_request_rebuild):
			product.changed.disconnect(_request_rebuild)
	_bound_products.clear()


func _reset_generated() -> void:
	_clear_generated()
	_generated = Node3D.new()
	_generated.name = "Generated"
	_generated.set_meta(&"generated_rack_boxes", true)
	add_child(_generated, false, Node.INTERNAL_MODE_BACK)


func _clear_generated() -> void:
	var stale: Array[Node] = []
	for child: Node in get_children(true):
		if child.has_meta(&"generated_rack_boxes"):
			stale.append(child)
	for child: Node in stale:
		remove_child(child)
		child.free()
	_generated = null


func _build_boxes() -> void:
	if box_scene == null:
		return
	var pool: Array[String] = _resolve_product_names()
	var eff_seed: int = _effective_seed()
	var rng := RandomNumberGenerator.new()
	rng.seed = eff_seed

	for level_idx: int in SHELF_PLATFORM_HEIGHTS.size():
		var platform_y: float = SHELF_PLATFORM_HEIGHTS[level_idx]
		var box_y: float = platform_y + BOX_BOTTOM_LOCAL_OFFSET * box_scale
		for col_idx: int in columns_per_shelf:
			var slot_idx: int = level_idx * columns_per_shelf + col_idx
			var product_name: String = _resolve_slot_product(level_idx, col_idx, slot_idx, pool, eff_seed)
			var box_node: Node3D = box_scene.instantiate() as Node3D
			if box_node == null:
				continue
			box_node.name = "BoxL%dS%d" % [level_idx + 1, col_idx + 1]
			var box_x: float = _column_x(col_idx)
			var yaw_rad: float = deg_to_rad(rng.randf_range(-yaw_jitter_degrees, yaw_jitter_degrees))
			var box_basis: Basis = Basis(Vector3.UP, yaw_rad) * Basis.from_scale(Vector3.ONE * box_scale)
			box_node.transform = Transform3D(box_basis, Vector3(box_x, box_y, 0.0))

			var product_box: ProductBox = box_node as ProductBox
			if product_box != null:
				product_box.box_capacity = box_capacity
				product_box.current_units = box_capacity
				product_box.product_name = product_name
			elif "product_name" in box_node:
				box_node.set("product_name", product_name)

			_generated.add_child(box_node)


func _column_x(col_idx: int) -> float:
	if columns_per_shelf <= 1:
		return 0.0
	var step: float = shelf_span_x / float(columns_per_shelf - 1)
	return -shelf_span_x * 0.5 + float(col_idx) * step


func _resolve_product_names() -> Array[String]:
	var names: Array[String] = []
	for item: GondolaProduct in catalog:
		if item != null and not item.product_name.is_empty() and not names.has(item.product_name):
			names.append(item.product_name)
	for extra: String in extra_products:
		var clean: String = extra.strip_edges()
		if not clean.is_empty() and not names.has(clean):
			names.append(clean)
	return names


func _resolve_slot_product(
	level_idx: int,
	col_idx: int,
	slot_idx: int,
	pool: Array[String],
	eff_seed: int
) -> String:
	if slot_idx < manual_slots.size() and not manual_slots[slot_idx].strip_edges().is_empty():
		return manual_slots[slot_idx].strip_edges()
	if pool.is_empty():
		return ""

	match distribution_mode:
		DistributionMode.MANUAL_SLOTS:
			if slot_idx < manual_slots.size():
				return manual_slots[slot_idx].strip_edges()
			return pool[posmod(slot_idx, pool.size())]
		DistributionMode.BY_SHELF_LEVEL:
			return pool[posmod(level_idx + eff_seed, pool.size())]
		DistributionMode.BY_COLUMN:
			return pool[posmod(col_idx + eff_seed, pool.size())]
		DistributionMode.RANDOM_SEEDED:
			var slot_rng := RandomNumberGenerator.new()
			slot_rng.seed = eff_seed * SEED_PRIME_X + level_idx * SEED_PRIME_Y + col_idx * SEED_PRIME_Z
			return pool[slot_rng.randi_range(0, pool.size() - 1)]
		_:
			return pool[posmod(slot_idx + level_idx + eff_seed, pool.size())]


func _effective_seed() -> int:
	if not auto_vary_by_position:
		return layout_seed
	var pos_hash: int = (
		int(round(position.x * 10.0)) * SEED_PRIME_X
		^ int(round(position.y * 10.0)) * SEED_PRIME_Y
		^ int(round(position.z * 10.0)) * SEED_PRIME_Z
	)
	return layout_seed + pos_hash
