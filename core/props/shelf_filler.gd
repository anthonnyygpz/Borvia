@tool
class_name ShelfFiller
extends Node3D

const HIDDEN_TRANSFORM := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const SEED_PRIME_SLOT := 73856093
const SEED_PRIME_LEVEL := 19349663
const SEED_PRIME_ROW := 83492791
const SEED_PRIME_COL := 49979687

@export var product_mesh: Mesh:
	set(value):
		product_mesh = value
		_request_rebuild()
@export var product_scale: float = 1.0:
	set(value):
		product_scale = value
		_request_rebuild()
@export var area_size: Vector2 = Vector2(1.0, 0.4):
	set(value):
		area_size = value
		_request_rebuild()
@export var level_heights: PackedFloat32Array = PackedFloat32Array([0.0]):
	set(value):
		level_heights = value
		_request_rebuild()
@export_range(1, 32, 1) var bays: int = 1:
	set(value):
		bays = value
		_request_rebuild()
@export var bay_gap: float = 0.0:
	set(value):
		bay_gap = value
		_request_rebuild()
@export var gap: float = 0.01:
	set(value):
		gap = value
		_request_rebuild()
@export var row_gap: float = -1.0: ## < 0 usa el valor de gap
	set(value):
		row_gap = value
		_request_rebuild()
@export var distribute_columns: bool = false:
	set(value):
		distribute_columns = value
		_request_rebuild()
@export_range(0, 32, 1) var max_columns: int = 0: ## 0 = llenar todo el ancho
	set(value):
		max_columns = value
		_request_rebuild()
@export_range(0, 16, 1) var max_rows: int = 1: ## 0 = llenar toda la profundidad
	set(value):
		max_rows = value
		_request_rebuild()
@export var item_offset: Vector3 = Vector3.ZERO:
	set(value):
		item_offset = value
		_request_rebuild()
@export var item_rotation_degrees: Vector3 = Vector3.ZERO:
	set(value):
		item_rotation_degrees = value
		_request_rebuild()
@export var position_jitter: Vector2 = Vector2.ZERO:
	set(value):
		position_jitter = value
		_request_rebuild()
@export_range(0.0, 180.0, 0.5) var rotation_jitter_y: float = 0.0:
	set(value):
		rotation_jitter_y = value
		_request_rebuild()
@export var jitter_seed: int = 0:
	set(value):
		jitter_seed = value
		_request_rebuild()
@export var visibility_distance: float = 15.0:
	set(value):
		visibility_distance = value
		_request_rebuild()

var _bay_instances: Array[MultiMeshInstance3D] = []
var _custom_slots: Array[Dictionary] = []
var _slot_offsets: PackedInt32Array = PackedInt32Array()
var _slot_counts: PackedInt32Array = PackedInt32Array()
var _slot_visible_counts: PackedInt32Array = PackedInt32Array()
var _all_transforms: Array[Transform3D] = []
var _batching: bool = false


func _ready() -> void:
	_rebuild()


func begin_batch() -> void:
	_batching = true


func end_batch() -> void:
	_batching = false
	_rebuild()


func apply_product(product: GondolaProduct) -> void:
	if product == null:
		return
	var was_batching: bool = _batching
	_batching = true
	product_mesh = product.mesh
	product_scale = product.product_scale
	gap = product.column_gap
	row_gap = product.row_gap
	distribute_columns = product.distribute_columns
	max_columns = product.max_columns
	max_rows = product.max_rows
	item_offset = product.item_offset
	item_rotation_degrees = product.item_rotation_degrees
	position_jitter = product.position_jitter
	rotation_jitter_y = product.rotation_jitter_y
	_batching = was_batching
	_request_rebuild()


func clear_custom_slots() -> void:
	_custom_slots.clear()
	_request_rebuild()


func add_custom_slot(
	slot_transform: Transform3D,
	slot_size: Vector2,
	heights: PackedFloat32Array,
	seed_offset: int = 0,
) -> int:
	var slot_index: int = _custom_slots.size()
	_custom_slots.append({
		"transform": slot_transform,
		"size": slot_size,
		"heights": heights,
		"seed": seed_offset,
	})
	_request_rebuild()
	return slot_index


func _request_rebuild() -> void:
	if _batching:
		return
	_rebuild()


func _rebuild() -> void:
	if _batching or not is_inside_tree():
		return
	_clear_bays()
	if product_mesh == null:
		return
	if not _custom_slots.is_empty():
		_rebuild_custom_slots()
		return
	var bay_length: float = _bay_length()
	for bay: int in bays:
		var slot_transforms: Array[Transform3D] = _slot_transforms(
			Vector2(bay_length, area_size.y),
			level_heights,
			bay,
		)
		_slot_offsets.append(_all_transforms.size())
		_slot_counts.append(slot_transforms.size())
		_slot_visible_counts.append(slot_transforms.size())
		_all_transforms.append_array(slot_transforms)
		_bay_instances.append(_create_bay(_bay_center(bay, bay_length), slot_transforms))


func _rebuild_custom_slots() -> void:
	for slot_index: int in _custom_slots.size():
		var slot: Dictionary = _custom_slots[slot_index]
		var slot_transform: Transform3D = slot["transform"]
		var slot_size: Vector2 = slot["size"]
		var heights: PackedFloat32Array = slot["heights"]
		var seed_offset: int = slot["seed"]
		var local_transforms: Array[Transform3D] = _slot_transforms(slot_size, heights, seed_offset)
		_slot_offsets.append(_all_transforms.size())
		_slot_counts.append(local_transforms.size())
		_slot_visible_counts.append(local_transforms.size())
		for local_xform: Transform3D in local_transforms:
			_all_transforms.append(slot_transform * local_xform)
	var instance := MultiMeshInstance3D.new()
	instance.name = "MultiMeshInstance3D"
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	instance.lod_bias = 0.65
	instance.visibility_range_end = 0.0 if Engine.is_editor_hint() else visibility_distance
	instance.multimesh = _build_multimesh(_all_transforms)
	add_child(instance)
	_bay_instances.append(instance)


func ensure_built() -> void:
	if _bay_instances.is_empty() and product_mesh != null:
		_rebuild()


func get_bay_instance(bay_index: int) -> MultiMeshInstance3D:
	ensure_built()
	if not _custom_slots.is_empty():
		if bay_index >= 0 and bay_index < _slot_counts.size() and not _bay_instances.is_empty():
			return _bay_instances[0]
		return null
	if bay_index >= 0 and bay_index < _bay_instances.size():
		return _bay_instances[bay_index]
	return null


func get_bay_instance_count(bay_index: int) -> int:
	ensure_built()
	if bay_index >= 0 and bay_index < _slot_counts.size():
		return _slot_counts[bay_index]
	var bay: MultiMeshInstance3D = get_bay_instance(bay_index)
	if bay and bay.multimesh:
		return bay.multimesh.instance_count
	return 0


func set_bay_stock_ratio(bay_index: int, ratio: float) -> void:
	var total: int = get_bay_instance_count(bay_index)
	if total <= 0:
		return
	var visible_count: int = int(round(clampf(ratio, 0.0, 1.0) * float(total)))
	set_bay_visible_count(bay_index, visible_count)


func set_bay_visible_count(bay_index: int, count: int) -> void:
	ensure_built()
	if bay_index < 0 or bay_index >= _slot_counts.size():
		return
	var total: int = _slot_counts[bay_index]
	var visible_count: int = clampi(count, 0, total)
	if _custom_slots.is_empty():
		var bay: MultiMeshInstance3D = get_bay_instance(bay_index)
		if is_instance_valid(bay) and bay.multimesh:
			bay.multimesh.visible_instance_count = visible_count
		_slot_visible_counts[bay_index] = visible_count
		return
	if _bay_instances.is_empty() or not is_instance_valid(_bay_instances[0]):
		return
	var multimesh: MultiMesh = _bay_instances[0].multimesh
	if multimesh == null:
		return
	var previous: int = _slot_visible_counts[bay_index]
	if previous == visible_count:
		return
	var offset: int = _slot_offsets[bay_index]
	if visible_count < previous:
		for index: int in range(visible_count, previous):
			multimesh.set_instance_transform(offset + index, HIDDEN_TRANSFORM)
	else:
		for index: int in range(previous, visible_count):
			multimesh.set_instance_transform(offset + index, _all_transforms[offset + index])
	_slot_visible_counts[bay_index] = visible_count


func _clear_bays() -> void:
	for instance: MultiMeshInstance3D in _bay_instances:
		if is_instance_valid(instance):
			remove_child(instance)
			instance.queue_free()
	_bay_instances.clear()
	_slot_offsets.clear()
	_slot_counts.clear()
	_slot_visible_counts.clear()
	_all_transforms.clear()


func _create_bay(center_x: float, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.position.x = center_x
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	instance.lod_bias = 0.65
	instance.visibility_range_end = 0.0 if Engine.is_editor_hint() else visibility_distance
	instance.multimesh = _build_multimesh(transforms)
	add_child(instance)
	return instance


func _build_multimesh(transforms: Array[Transform3D]) -> MultiMesh:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = product_mesh
	multimesh.instance_count = transforms.size()
	for index: int in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])
	return multimesh


func _slot_transforms(
	slot_size: Vector2,
	heights: PackedFloat32Array,
	seed_offset: int,
) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var bounds: AABB = product_mesh.get_aabb()
	var base_rotation: Basis = Basis.from_euler(item_rotation_degrees * (PI / 180.0))
	var base_basis: Basis = base_rotation * Basis.from_scale(Vector3.ONE * product_scale)
	var rotated_bounds: AABB = Transform3D(base_basis, Vector3.ZERO) * bounds
	var footprint: Vector3 = rotated_bounds.size
	if footprint.x <= 0.0 or footprint.z <= 0.0:
		return result
	var col_gap: float = maxf(gap, 0.0)
	var depth_gap: float = col_gap if row_gap < 0.0 else maxf(row_gap, 0.0)
	var columns: int = _column_count(slot_size.x, footprint.x, col_gap)
	var rows: int = _row_count(slot_size.y, footprint.z, depth_gap)
	if columns <= 0 or rows <= 0:
		return result
	var step_x: float = (
		slot_size.x / float(columns)
		if (distribute_columns and columns > 1)
		else (footprint.x + col_gap)
	)
	var step_z: float = footprint.z + depth_gap
	var front_to_back: bool = not _custom_slots.is_empty()
	var front_z: float = (
		(slot_size.y * 0.5 - footprint.z * 0.5)
		if front_to_back
		else (-slot_size.y * 0.5 + footprint.z * 0.5)
	)
	var bottom_center := Vector3(
		rotated_bounds.get_center().x,
		rotated_bounds.position.y,
		rotated_bounds.get_center().z,
	)
	var has_jitter: bool = (
		position_jitter.x > 0.0 or position_jitter.y > 0.0 or rotation_jitter_y > 0.0
	)
	var rng := RandomNumberGenerator.new()
	var max_jx: float = minf(position_jitter.x, maxf((step_x - footprint.x) * 0.45, 0.0))
	var max_jz: float = minf(position_jitter.y, maxf(depth_gap * 0.45, 0.0))

	for level_idx: int in heights.size():
		var height: float = heights[level_idx]
		for row_inv: int in rows:
			var row: int = rows - 1 - row_inv
			for column: int in columns:
				var x: float = (float(column) - float(columns - 1) * 0.5) * step_x
				var z: float = (
					(front_z - float(row) * step_z)
					if front_to_back
					else (front_z + float(row) * step_z)
				)
				var final_basis: Basis = base_basis
				var pivot_offset: Vector3 = -bottom_center + item_offset
				if has_jitter:
					rng.seed = (
						jitter_seed
						+ seed_offset * SEED_PRIME_SLOT
						+ level_idx * SEED_PRIME_LEVEL
						+ row * SEED_PRIME_ROW
						+ column * SEED_PRIME_COL
					)
					if max_jx > 0.0:
						x += rng.randf_range(-max_jx, max_jx)
					if max_jz > 0.0:
						z += rng.randf_range(-max_jz, max_jz)
					if rotation_jitter_y > 0.0:
						var yaw: float = deg_to_rad(
							rng.randf_range(-rotation_jitter_y, rotation_jitter_y)
						)
						var yaw_basis := Basis(Vector3.UP, yaw)
						final_basis = yaw_basis * base_basis
						pivot_offset = -(yaw_basis * bottom_center) + item_offset
				result.append(Transform3D(final_basis, Vector3(x, height, z) + pivot_offset))
	return result


func _column_count(width: float, item_width: float, item_gap: float) -> int:
	var fitting: int = _fit(width, item_width, item_gap)
	return fitting if max_columns <= 0 else mini(fitting, max_columns)


func _row_count(depth: float, item_depth: float, item_gap: float) -> int:
	var fitting: int = _fit(depth, item_depth, item_gap)
	return fitting if max_rows <= 0 else mini(fitting, max_rows)


func _bay_length() -> float:
	return (area_size.x - bay_gap * float(bays - 1)) / float(bays)


func local_bay_center(bay_index: int) -> float:
	return _bay_center(bay_index, _bay_length())


func _bay_center(bay: int, bay_length: float) -> float:
	return -area_size.x * 0.5 + bay_length * 0.5 + float(bay) * (bay_length + bay_gap)


func _fit(length: float, size: float, item_gap: float) -> int:
	if size <= 0.0:
		return 0
	return maxi(int((length + item_gap) / (size + item_gap)), 0)
