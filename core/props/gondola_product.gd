@tool
class_name GondolaProduct
extends Resource

const ALL_SHELF_LEVELS_MASK := 15

@export var product_name: String = "":
	set(value):
		if product_name == value:
			return
		product_name = value
		emit_changed()

@export var mesh: Mesh:
	set(value):
		if mesh == value:
			return
		if mesh != null and mesh.changed.is_connected(emit_changed):
			mesh.changed.disconnect(emit_changed)
		mesh = value
		if mesh != null and not mesh.changed.is_connected(emit_changed):
			mesh.changed.connect(emit_changed)
		emit_changed()

@export var product_scale: float = 0.1:
	set(value):
		if is_equal_approx(product_scale, value):
			return
		product_scale = value
		emit_changed()

@export_group("Placement")
@export_range(0.0, 0.5, 0.001) var column_gap: float = 0.015:
	set(value):
		var clamped: float = maxf(value, 0.0)
		if is_equal_approx(column_gap, clamped):
			return
		column_gap = clamped
		emit_changed()

@export_range(0.0, 0.5, 0.001) var row_gap: float = 0.015:
	set(value):
		var clamped: float = maxf(value, 0.0)
		if is_equal_approx(row_gap, clamped):
			return
		row_gap = clamped
		emit_changed()

@export var distribute_columns: bool = true:
	set(value):
		if distribute_columns == value:
			return
		distribute_columns = value
		emit_changed()

@export_range(0, 32, 1) var max_columns: int = 0: ## 0 llena todo el ancho
	set(value):
		var clamped: int = maxi(value, 0)
		if max_columns == clamped:
			return
		max_columns = clamped
		emit_changed()

@export_range(0, 16, 1) var max_rows: int = 1: ## 0 llena toda la profundidad
	set(value):
		var clamped: int = maxi(value, 0)
		if max_rows == clamped:
			return
		max_rows = clamped
		emit_changed()

@export_flags("Nivel 1:1", "Nivel 2:2", "Nivel 3:4", "Nivel 4:8")
var shelf_mask: int = ALL_SHELF_LEVELS_MASK:
	set(value):
		var clamped: int = clampi(value, 0, ALL_SHELF_LEVELS_MASK)
		if shelf_mask == clamped:
			return
		shelf_mask = clamped
		emit_changed()

@export_group("Transform & Variation")
@export var item_offset: Vector3 = Vector3.ZERO:
	set(value):
		if item_offset.is_equal_approx(value):
			return
		item_offset = value
		emit_changed()

@export var item_rotation_degrees: Vector3 = Vector3.ZERO:
	set(value):
		if item_rotation_degrees.is_equal_approx(value):
			return
		item_rotation_degrees = value
		emit_changed()

@export var position_jitter: Vector2 = Vector2.ZERO:
	set(value):
		var clamped := Vector2(maxf(value.x, 0.0), maxf(value.y, 0.0))
		if position_jitter.is_equal_approx(clamped):
			return
		position_jitter = clamped
		emit_changed()

@export_range(0.0, 180.0, 0.5) var rotation_jitter_y: float = 0.0:
	set(value):
		var clamped: float = clampf(value, 0.0, 180.0)
		if is_equal_approx(rotation_jitter_y, clamped):
			return
		rotation_jitter_y = clamped
		emit_changed()


func is_enabled_on_level(level_index: int) -> bool:
	if level_index < 0:
		return false
	return (shelf_mask & (1 << level_index)) != 0


