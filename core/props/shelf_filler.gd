@tool
class_name ShelfFiller
extends Node3D

@export var product_mesh: Mesh:
	set(value):
		product_mesh = value
		_rebuild()
@export var product_scale: float = 1.0:
	set(value):
		product_scale = value
		_rebuild()
@export var area_size: Vector2 = Vector2(1.0, 0.4):
	set(value):
		area_size = value
		_rebuild()
@export var level_heights: PackedFloat32Array = PackedFloat32Array([0.0]):
	set(value):
		level_heights = value
		_rebuild()
@export_range(1, 32, 1) var bays: int = 1:
	set(value):
		bays = value
		_rebuild()
@export var bay_gap: float = 0.0:
	set(value):
		bay_gap = value
		_rebuild()
@export var gap: float = 0.01:
	set(value):
		gap = value
		_rebuild()
@export_range(0, 16, 1) var max_rows: int = 1: ## 0 = llenar toda la profundidad
	set(value):
		max_rows = value
		_rebuild()
@export var visibility_distance: float = 15.0:
	set(value):
		visibility_distance = value
		_rebuild()

var _bay_instances: Array[MultiMeshInstance3D] = []


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	_clear_bays()
	if product_mesh == null:
		return
	var bay_length: float = _bay_length()
	for bay: int in bays:
		_bay_instances.append(_create_bay(_bay_center(bay, bay_length), bay_length))


func ensure_built() -> void:
	if _bay_instances.is_empty() and product_mesh != null:
		_rebuild()


func get_bay_instance(bay_index: int) -> MultiMeshInstance3D:
	ensure_built()
	if bay_index >= 0 and bay_index < _bay_instances.size():
		return _bay_instances[bay_index]
	return null


func get_bay_instance_count(bay_index: int) -> int:
	var bay: MultiMeshInstance3D = get_bay_instance(bay_index)
	if bay and bay.multimesh:
		return bay.multimesh.instance_count
	return 0


func set_bay_stock_ratio(bay_index: int, ratio: float) -> void:
	var bay: MultiMeshInstance3D = get_bay_instance(bay_index)
	if not is_instance_valid(bay) or not bay.multimesh:
		return
	var total: int = bay.multimesh.instance_count
	var visible_count: int = int(round(clampf(ratio, 0.0, 1.0) * float(total)))
	bay.multimesh.visible_instance_count = visible_count


func set_bay_visible_count(bay_index: int, count: int) -> void:
	var bay: MultiMeshInstance3D = get_bay_instance(bay_index)
	if not is_instance_valid(bay) or not bay.multimesh:
		return
	var total: int = bay.multimesh.instance_count
	var visible_count: int = clampi(count, 0, total)
	bay.multimesh.visible_instance_count = visible_count


func _clear_bays() -> void:
	for instance: MultiMeshInstance3D in _bay_instances:
		if is_instance_valid(instance):
			instance.queue_free()
	_bay_instances.clear()


func _create_bay(center_x: float, bay_length: float) -> MultiMeshInstance3D:
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.position.x = center_x
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = visibility_distance
	instance.multimesh = _build_multimesh(_bay_transforms(bay_length))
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


func _bay_transforms(bay_length: float) -> Array[Transform3D]:
	var bounds: AABB = product_mesh.get_aabb()
	var footprint: Vector3 = bounds.size * product_scale
	var pivot_offset: Vector3 = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * product_scale
	var columns: int = _fit(bay_length, footprint.x)
	var rows: int = _row_count(footprint.z)
	var step: Vector2 = Vector2(footprint.x + gap, footprint.z + gap)
	var front_z: float = -area_size.y * 0.5 + footprint.z * 0.5
	var basis_scaled: Basis = Basis.from_scale(Vector3.ONE * product_scale)
	var result: Array[Transform3D] = []
	for height: float in level_heights:
		for row: int in rows:
			for column: int in columns:
				var x: float = (column - (columns - 1) * 0.5) * step.x
				var z: float = front_z + row * step.y
				result.append(Transform3D(basis_scaled, Vector3(x, height, z) + pivot_offset))
	return result


func _row_count(depth: float) -> int:
	var fitting: int = _fit(area_size.y, depth)
	return fitting if max_rows == 0 else mini(fitting, max_rows)


func _bay_length() -> float:
	return (area_size.x - bay_gap * (bays - 1)) / bays


func _bay_center(bay: int, bay_length: float) -> float:
	return -area_size.x * 0.5 + bay_length * 0.5 + bay * (bay_length + bay_gap)


func _fit(length: float, size: float) -> int:
	return maxi(int((length + gap) / (size + gap)), 0)
