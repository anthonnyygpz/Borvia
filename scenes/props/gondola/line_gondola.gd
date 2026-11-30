@tool
class_name LineGondola
extends StaticBody3D

enum DistributionMode {
	MANUAL_BAYS,
	ALTERNATING_BLOCKS,
	BY_SHELF_LEVEL,
	BLOCKS_AND_LEVELS,
	RANDOM_SEEDED,
}

enum FaceMode {
	BOTH_FACES,
	POSITIVE_ONLY,
	NEGATIVE_ONLY,
}

const MODULE_SPACING := 1.05
const MODULE_SCALE := 0.5
const MODULE_Y := 0.0
const BAY_GAP := 0.06
const SHELF_DEPTH := 0.41
const AISLE_OFFSET := 0.8
const SECTION_Y := 0.824
const LEVEL_COUNT := 4
const LEVEL_CLEARANCE_BOTTOM := 0.03
const LEVEL_CLEARANCE_TOP := 0.32
const BASE_VISIBILITY_DISTANCE := 15.0
const POSITIVE_FILLER_Z := 0.27
const NEGATIVE_FILLER_Z := -0.27
const WALL_OUTSET := 0.535039
const WALL_Y := 0.844992
const WALL_Z_OFFSET := 0.243755
const WALL_SCALE := 0.85
const COLLISION_PADDING := 0.540326
const COLLISION_HEIGHT := 1.59
const COLLISION_DEPTH := 1.0
const COLLISION_Y := 0.795
const COLLISION_Z := 0.0

@export_group("Distribution")
@export var face_mode: FaceMode = FaceMode.BOTH_FACES:
	set(value):
		if face_mode == value:
			return
		face_mode = value
		_request_rebuild()

@export var single_line_structure: bool = true:
	set(value):
		if single_line_structure == value:
			return
		single_line_structure = value
		_request_rebuild()

@export var distribution_mode: DistributionMode = DistributionMode.MANUAL_BAYS:
	set(value):
		if distribution_mode == value:
			return
		distribution_mode = value
		_request_rebuild()

@export var catalog: Array[GondolaProduct] = []:
	set(value):
		catalog = value
		if not _fitting:
			_request_rebuild()

@export_range(1, 16, 1) var block_size: int = 2:
	set(value):
		var next: int = clampi(value, 1, 16)
		if block_size == next:
			return
		block_size = next
		_request_rebuild()

@export_range(1, 4, 1) var levels_per_product: int = 2:
	set(value):
		var next: int = clampi(value, 1, LEVEL_COUNT)
		if levels_per_product == next:
			return
		levels_per_product = next
		_request_rebuild()

@export_range(1, 16, 1) var rows_per_shelf: int = 1:
	set(value):
		var next: int = clampi(value, 1, 16)
		if rows_per_shelf == next:
			return
		rows_per_shelf = next
		_request_rebuild()

@export var offset_negative_face: bool = true:
	set(value):
		if offset_negative_face == value:
			return
		offset_negative_face = value
		_request_rebuild()

@export var layout_seed: int = 0:
	set(value):
		if layout_seed == value:
			return
		layout_seed = value
		_request_rebuild()

@export var auto_vary_by_position: bool = false:
	set(value):
		if auto_vary_by_position == value:
			return
		auto_vary_by_position = value
		_request_rebuild()

@export_group("Cara +Z")
@export var enable_positive_face: bool = true:
	set(value):
		if enable_positive_face == value:
			return
		enable_positive_face = value
		_request_rebuild()

@export var positive_face: Array[GondolaProduct] = []:
	## Índice 0 es el extremo +X. Una entrada por sección; vacío la deja sin producto.
	set(value):
		positive_face = value
		if not _fitting:
			_request_rebuild()

@export var positive_levels: Array[GondolaProduct] = []:
	## Opcional: hasta 4 entradas (Nivel 1 abajo a Nivel 4 arriba) para por piso en Cara +Z.
	set(value):
		positive_levels = value
		if not _fitting:
			_request_rebuild()

@export_group("Cara -Z")
@export var enable_negative_face: bool = true:
	set(value):
		if enable_negative_face == value:
			return
		enable_negative_face = value
		_request_rebuild()

@export var negative_face: Array[GondolaProduct] = []:
	## Índice 0 es el extremo +X. Una entrada por sección; vacío la deja sin producto.
	set(value):
		negative_face = value
		if not _fitting:
			_request_rebuild()

@export var negative_levels: Array[GondolaProduct] = []:
	## Opcional: hasta 4 entradas (Nivel 1 abajo a Nivel 4 arriba) para por piso en Cara -Z.
	set(value):
		negative_levels = value
		if not _fitting:
			_request_rebuild()

@export_group("Structure")
@export var module_scene: PackedScene:
	set(value):
		if module_scene == value:
			return
		module_scene = value
		_request_rebuild()

@export var section_scene: PackedScene:
	set(value):
		if section_scene == value:
			return
		section_scene = value
		_request_rebuild()

@export var end_wall_mesh: Mesh:
	set(value):
		if end_wall_mesh == value:
			return
		end_wall_mesh = value
		_request_rebuild()

@export_range(1, 32, 1) var module_count: int = 8:
	set(value):
		var next: int = clampi(value, 1, 32)
		if module_count == next:
			return
		var prev_count: int = module_count
		module_count = next
		if module_count > prev_count:
			_grow_faces()
		_request_rebuild()

@export_range(0.0, 1.0, 0.05) var initial_stock_ratio: float = 1.0:
	set(value):
		var next: float = clampf(value, 0.0, 1.0)
		if is_equal_approx(initial_stock_ratio, next):
			return
		initial_stock_ratio = next
		_request_rebuild()

var _generated: Node3D
var _queued_frame: int = -1
var _fitting: bool = false
var _bound_products: Array[GondolaProduct] = []


func _init() -> void:
	_on_script_reloaded.call_deferred()


func _enter_tree() -> void:
	_sync_script_editor_buffer()
	_request_rebuild()


func _exit_tree() -> void:
	_queued_frame = -1
	_clear_generated()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXTENSION_RELOADED:
		_on_script_reloaded.call_deferred()
	elif what == NOTIFICATION_TRANSFORM_CHANGED and auto_vary_by_position:
		_request_rebuild()


func _on_script_reloaded() -> void:
	_sync_script_editor_buffer()
	if not is_inside_tree():
		return
	set_notify_transform(true)
	notify_property_list_changed()
	_request_rebuild()


func _sync_script_editor_buffer() -> void:
	if not Engine.is_editor_hint():
		return
	var current_script: Script = get_script() as Script
	if current_script == null:
		return
	var disk_text: String = FileAccess.get_file_as_string(current_script.resource_path)
	if disk_text.is_empty():
		disk_text = current_script.source_code
	if disk_text.is_empty():
		return
	if not ClassDB.can_instantiate("EditorPlugin"):
		return
	var plugin: Node = ClassDB.instantiate("EditorPlugin") as Node
	if plugin == null:
		return
	var editor_interface: Object = plugin.call("get_editor_interface")
	plugin.free()
	if editor_interface == null:
		return
	var script_editor: Object = editor_interface.call("get_script_editor")
	if script_editor == null:
		return
	var open_scripts: Array = script_editor.call("get_open_scripts")
	var open_editors: Array = script_editor.call("get_open_script_editors")
	for i: int in mini(open_scripts.size(), open_editors.size()):
		if open_scripts[i] == current_script:
			var ed: Object = open_editors[i]
			if ed != null and ed.has_method("get_base_editor"):
				var code_edit: Object = ed.call("get_base_editor")
				if code_edit != null and code_edit.get("text") != disk_text:
					code_edit.set("text", disk_text)
					if code_edit.has_method("tag_saved_version"):
						code_edit.call("tag_saved_version")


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
	_reset_generated()
	_bind_products()
	_build_structure()
	_build_products()


func _is_positive_face_active() -> bool:
	if face_mode == FaceMode.NEGATIVE_ONLY or enable_positive_face == false:
		return false
	return _face_has_configured_products(positive_face, positive_levels)


func _is_negative_face_active() -> bool:
	if face_mode == FaceMode.POSITIVE_ONLY or enable_negative_face == false:
		return false
	return _face_has_configured_products(negative_face, negative_levels)


func _face_has_configured_products(
	face: Array[GondolaProduct],
	levels: Array[GondolaProduct],
) -> bool:
	for product: GondolaProduct in face:
		if product != null:
			return true
	for product: GondolaProduct in levels:
		if product != null:
			return true
	return false


func _has_positive_structure() -> bool:
	if single_line_structure == false:
		return true
	return _is_positive_face_active()


func _has_negative_structure() -> bool:
	if single_line_structure == false:
		return true
	return _is_negative_face_active()


func _has_positive_products() -> bool:
	return _is_positive_face_active()


func _has_negative_products() -> bool:
	return _is_negative_face_active()


func _bind_products() -> void:
	for product: GondolaProduct in _bound_products:
		if product != null and product.changed.is_connected(_request_rebuild):
			product.changed.disconnect(_request_rebuild)
	_bound_products.clear()
	for product: GondolaProduct in _assigned_products():
		if not product.changed.is_connected(_request_rebuild):
			product.changed.connect(_request_rebuild)
		_bound_products.append(product)


func _reset_generated() -> void:
	_clear_generated()
	_generated = Node3D.new()
	_generated.name = "Generated"
	_generated.set_meta(&"generated", true)
	add_child(_generated, false, Node.INTERNAL_MODE_BACK)


func _clear_generated() -> void:
	var stale: Array[Node] = []
	for child: Node in get_children(true):
		if child.has_meta(&"generated"):
			stale.append(child)
	for child: Node in stale:
		remove_child(child)
		child.free()
	_generated = null


func _build_structure() -> void:
	_build_modules()
	_build_walls()
	_build_collision()


func _build_modules() -> void:
	if module_scene == null:
		push_warning("LineGondola: falta la escena del módulo.")
		return
	var has_pos: bool = _has_positive_structure()
	var has_neg: bool = _has_negative_structure()
	if not has_pos and not has_neg:
		return
	for index: int in module_count:
		var module: Node3D = module_scene.instantiate() as Node3D
		if module == null:
			push_warning("LineGondola: la escena del módulo no es un Node3D.")
			return
		module.name = "Gondola%02d" % (index + 1)
		module.position = Vector3(_bay_x(index), MODULE_Y, 0.0)
		module.scale = Vector3.ONE * MODULE_SCALE
		_configure_module_faces(module, has_pos, has_neg)
		_generated.add_child(module)


func _configure_module_faces(module: Node3D, has_pos: bool, has_neg: bool) -> void:
	if not has_pos:
		_remove_module_child(module, "BasePositive")
		_remove_module_child(module, "ShelvesPositive")
	if not has_neg:
		_remove_module_child(module, "BaseNegative")
		_remove_module_child(module, "ShelvesNegative")


func _remove_module_child(module: Node3D, child_name: String) -> void:
	var child: Node = module.get_node_or_null(child_name)
	if child != null:
		module.remove_child(child)
		child.free()


func _build_walls() -> void:
	if end_wall_mesh == null:
		return
	var start_x: float = _bay_x(0) + WALL_OUTSET
	var end_x: float = _bay_x(module_count - 1) - WALL_OUTSET
	if _has_positive_structure():
		_add_wall("WallStartPositive", start_x, false)
		_add_wall("WallEndPositive", end_x, false)
	if _has_negative_structure():
		_add_wall("WallStartNegative", start_x, true)
		_add_wall("WallEndNegative", end_x, true)


func _add_wall(wall_name: String, x: float, negative: bool) -> void:
	var wall := MeshInstance3D.new()
	wall.name = wall_name
	wall.mesh = end_wall_mesh
	var wall_basis: Basis = (
		Basis(Vector3.UP, PI).scaled(Vector3.ONE * WALL_SCALE)
		if negative
		else Basis.from_scale(Vector3.ONE * WALL_SCALE)
	)
	var z: float = -WALL_Z_OFFSET if negative else WALL_Z_OFFSET
	wall.transform = Transform3D(wall_basis, Vector3(x, WALL_Y, z))
	_generated.add_child(wall)


func _build_collision() -> void:
	var has_pos: bool = _has_positive_structure()
	var has_neg: bool = _has_negative_structure()
	if not has_pos and not has_neg:
		return
	var span: float = _gondola_span()
	var depth: float = COLLISION_DEPTH if (has_pos and has_neg) else COLLISION_DEPTH * 0.5
	var z_offset: float = COLLISION_Z
	if has_pos and not has_neg:
		z_offset = COLLISION_Z + COLLISION_DEPTH * 0.25
	elif has_neg and not has_pos:
		z_offset = COLLISION_Z - COLLISION_DEPTH * 0.25
	var shape := BoxShape3D.new()
	shape.size = Vector3(span + COLLISION_PADDING * 2.0, COLLISION_HEIGHT, depth)
	var collision := CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	collision.shape = shape
	collision.position = Vector3(_gondola_center_x(), COLLISION_Y, z_offset)
	collision.set_meta(&"generated", true)
	add_child(collision, false, Node.INTERNAL_MODE_BACK)


func _build_products() -> void:
	if section_scene == null:
		push_warning("LineGondola: falta la escena de sección; los productos no se pueden agarrar.")
	var build_pos: bool = _has_positive_products()
	var build_neg: bool = _has_negative_products()
	if distribution_mode == DistributionMode.MANUAL_BAYS:
		if build_pos:
			_warn_extra(positive_face, "+Z")
		if build_neg:
			_warn_extra(negative_face, "-Z")
	var pool: Array[GondolaProduct] = _resolve_product_pool()
	var fillers: Dictionary[GondolaProduct, ShelfFiller] = {}
	var section_specs: Array[Dictionary] = []
	if build_pos:
		_collect_face_slots(false, pool, fillers, section_specs)
	if build_neg:
		_collect_face_slots(true, pool, fillers, section_specs)
	for filler: ShelfFiller in fillers.values():
		filler.end_batch()
	for spec: Dictionary in section_specs:
		_create_section(spec)


func _warn_extra(face: Array[GondolaProduct], face_name: String) -> void:
	if face.size() <= module_count:
		return
	push_warning(
		"LineGondola: la cara %s tiene %d secciones y la góndola solo tiene %d. Las sobrantes no se colocan."
		% [face_name, face.size(), module_count]
	)


func _collect_face_slots(
	negative: bool,
	pool: Array[GondolaProduct],
	fillers: Dictionary[GondolaProduct, ShelfFiller],
	section_specs: Array[Dictionary],
) -> void:
	var slot_size := Vector2(MODULE_SPACING - BAY_GAP, SHELF_DEPTH)
	var filler_z: float = NEGATIVE_FILLER_Z if negative else POSITIVE_FILLER_Z
	var slot_basis: Basis = Basis(Vector3.UP, PI) if negative else Basis.IDENTITY
	var center_x: float = _gondola_center_x()

	for bay: int in module_count:
		var bay_levels: Array[GondolaProduct] = _resolve_bay_levels(negative, bay, pool)
		var groups: Array[Dictionary] = _group_bay_levels(bay_levels)
		for group: Dictionary in groups:
			var product: GondolaProduct = group["product"]
			var heights: PackedFloat32Array = group["heights"]
			var min_level: int = group["min_level"]
			var max_level: int = group["max_level"]
			var is_full_bay: bool = group["is_full_bay"]
			var filler: ShelfFiller = _get_or_create_filler(fillers, product)
			var slot_transform := Transform3D(
				slot_basis,
				Vector3(_bay_x(bay) - center_x, 0.0, filler_z),
			)
			var slot_seed: int = (1000 if negative else 0) + bay * 10 + min_level
			var bay_index: int = filler.add_custom_slot(
				slot_transform,
				slot_size,
				heights,
				slot_seed,
			)
			if product.product_name.is_empty() or section_scene == null:
				continue
			section_specs.append({
				"product": product,
				"filler": filler,
				"bay": bay,
				"bay_index": bay_index,
				"negative": negative,
				"min_level": min_level,
				"max_level": max_level,
				"is_full_bay": is_full_bay,
			})


func _get_or_create_filler(
	fillers: Dictionary[GondolaProduct, ShelfFiller],
	product: GondolaProduct,
) -> ShelfFiller:
	if fillers.has(product):
		return fillers[product]
	var filler := ShelfFiller.new()
	var suffix: String = _token(product.product_name)
	if _has_filler_named(fillers, "Filler" + suffix):
		suffix += "%02d" % (fillers.size() + 1)
	filler.name = "Filler" + suffix
	filler.position = Vector3(_gondola_center_x(), 0.0, 0.0)
	filler.visibility_distance = BASE_VISIBILITY_DISTANCE + _gondola_span() * 0.5
	filler.jitter_seed = _effective_seed()
	filler.begin_batch()
	filler.apply_product(product)
	filler.max_columns = 0
	filler.max_rows = 1 if rows_per_shelf <= 0 else maxi(rows_per_shelf, 1)
	_generated.add_child(filler)
	fillers[product] = filler
	return filler


func _has_filler_named(fillers: Dictionary[GondolaProduct, ShelfFiller], target_name: String) -> bool:
	for existing: ShelfFiller in fillers.values():
		if existing.name == target_name:
			return true
	return false


func _resolve_bay_levels(
	negative: bool,
	bay: int,
	pool: Array[GondolaProduct],
) -> Array[GondolaProduct]:
	var face: Array[GondolaProduct] = negative_face if negative else positive_face
	var levels_override: Array[GondolaProduct] = negative_levels if negative else positive_levels
	var result: Array[GondolaProduct] = []
	result.resize(LEVEL_COUNT)

	var eff_seed: int = _effective_seed()
	var face_shift: int = 1 if (negative and offset_negative_face) else 0
	var block_idx: int = floori(float(bay) / float(maxi(block_size, 1)))

	for level: int in LEVEL_COUNT:
		var chosen: GondolaProduct = null
		match distribution_mode:
			DistributionMode.MANUAL_BAYS:
				if level < levels_override.size() and levels_override[level] != null:
					chosen = levels_override[level]
				elif bay < face.size():
					chosen = face[bay]
			DistributionMode.ALTERNATING_BLOCKS:
				if not pool.is_empty():
					var idx: int = posmod(block_idx + face_shift + eff_seed, pool.size())
					chosen = pool[idx]
			DistributionMode.BY_SHELF_LEVEL:
				if level < levels_override.size() and levels_override[level] != null:
					chosen = levels_override[level]
				elif not pool.is_empty():
					var lvl_group: int = floori(float(level) / float(maxi(levels_per_product, 1)))
					var idx: int = posmod(lvl_group + face_shift + eff_seed, pool.size())
					chosen = pool[idx]
			DistributionMode.BLOCKS_AND_LEVELS:
				if not pool.is_empty():
					var lvl_group: int = floori(float(level) / float(maxi(levels_per_product, 1)))
					var idx: int = posmod(block_idx + lvl_group + face_shift + eff_seed, pool.size())
					chosen = pool[idx]
			DistributionMode.RANDOM_SEEDED:
				if not pool.is_empty():
					var lvl_group: int = floori(float(level) / float(maxi(levels_per_product, 1)))
					var rng := RandomNumberGenerator.new()
					rng.seed = (
						eff_seed * 73856093
						+ (19349663 if negative else 0)
						+ block_idx * 83492791
						+ lvl_group * 49979687
					)
					chosen = pool[rng.randi_range(0, pool.size() - 1)]

		if chosen != null and chosen.mesh != null and chosen.is_enabled_on_level(level):
			result[level] = chosen
	return result


func _group_bay_levels(bay_levels: Array[GondolaProduct]) -> Array[Dictionary]:
	var all_heights: PackedFloat32Array = _level_heights()
	var groups: Array[Dictionary] = []
	var index: int = 0
	while index < LEVEL_COUNT:
		var product: GondolaProduct = bay_levels[index]
		if product == null or product.mesh == null:
			index += 1
			continue
		var min_level: int = index
		var max_level: int = index
		var heights := PackedFloat32Array([all_heights[index]])
		while max_level + 1 < LEVEL_COUNT and bay_levels[max_level + 1] == product:
			max_level += 1
			heights.append(all_heights[max_level])
		groups.append({
			"product": product,
			"heights": heights,
			"min_level": min_level,
			"max_level": max_level,
			"is_full_bay": min_level == 0 and max_level == LEVEL_COUNT - 1,
		})
		index = max_level + 1
	return groups


func _create_section(spec: Dictionary) -> void:
	var product: GondolaProduct = spec["product"]
	var filler: ShelfFiller = spec["filler"]
	var bay: int = spec["bay"]
	var bay_index: int = spec["bay_index"]
	var negative: bool = spec["negative"]
	var min_level: int = spec["min_level"]
	var max_level: int = spec["max_level"]
	var is_full_bay: bool = spec["is_full_bay"]

	var node: Node = section_scene.instantiate()
	var section: ShelfSection = node as ShelfSection
	if section == null:
		node.free()
		push_warning("LineGondola: la escena de sección no tiene ShelfSection.")
		return
	var level_token: String = (
		""
		if is_full_bay
		else ("L%d" % (min_level + 1) if min_level == max_level else "L%dTo%d" % [min_level + 1, max_level + 1])
	)
	section.name = "Section%s%02d%s%s" % [
		_face_token(negative),
		bay + 1,
		level_token,
		_token(product.product_name),
	]
	section.product_name = product.product_name
	section.shelf_filler = filler
	section.bay_index = bay_index
	if not Engine.is_editor_hint() and filler != null:
		var bay_total: int = filler.get_bay_instance_count(bay_index)
		if bay_total > 0:
			section.max_stock = bay_total
			section.current_stock = clampi(int(round(float(bay_total) * initial_stock_ratio)), 0, bay_total)
	section.position = Vector3(_bay_x(bay), SECTION_Y, -AISLE_OFFSET if negative else AISLE_OFFSET)
	if negative:
		section.rotation.y = PI
	if not is_full_bay:
		_fit_section_levels(section, min_level, max_level)
	_generated.add_child(section)


func _fit_section_levels(section: ShelfSection, min_level: int, max_level: int) -> void:
	var heights: PackedFloat32Array = _level_heights()
	var bottom_y: float = heights[min_level] - LEVEL_CLEARANCE_BOTTOM
	var top_y: float = heights[max_level] + LEVEL_CLEARANCE_TOP
	var center_y: float = (bottom_y + top_y) * 0.5
	var span_y: float = maxf(top_y - bottom_y, 0.25)

	section.position.y = center_y
	var area_collision := section.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if area_collision:
		area_collision.position.y = SECTION_Y - center_y

	var maker := section.get_node_or_null("InteractMaker") as Node3D
	if maker == null:
		return
	var maker_collision := maker.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if maker_collision == null or not (maker_collision.shape is BoxShape3D):
		return
	var base_box: BoxShape3D = maker_collision.shape as BoxShape3D
	var fitted_box := BoxShape3D.new()
	fitted_box.size = Vector3(base_box.size.x, span_y, base_box.size.z)
	maker_collision.shape = fitted_box


func _grow_faces() -> void:
	if _fitting:
		return
	var positive: Array[GondolaProduct] = (
		_grown(positive_face) if not positive_face.is_empty() else positive_face
	)
	var negative: Array[GondolaProduct] = (
		_grown(negative_face) if not negative_face.is_empty() else negative_face
	)
	if positive == positive_face and negative == negative_face:
		return
	_fitting = true
	if positive != positive_face:
		positive_face = positive
	if negative != negative_face:
		negative_face = negative
	_fitting = false
	notify_property_list_changed()


func _grown(face: Array[GondolaProduct]) -> Array[GondolaProduct]:
	if face.size() >= module_count:
		return face
	var next: Array[GondolaProduct] = []
	next.assign(face)
	next.resize(module_count)
	return next


func _resolve_product_pool() -> Array[GondolaProduct]:
	var pool: Array[GondolaProduct] = []
	for product: GondolaProduct in catalog:
		_remember_product(pool, product)
	if not pool.is_empty():
		return pool
	for product: GondolaProduct in _assigned_products():
		_remember_product(pool, product)
	return pool


func _assigned_products() -> Array[GondolaProduct]:
	var assigned: Array[GondolaProduct] = []
	for product: GondolaProduct in catalog:
		_remember_product(assigned, product)
	for product: GondolaProduct in positive_face:
		_remember_product(assigned, product)
	for product: GondolaProduct in negative_face:
		_remember_product(assigned, product)
	for product: GondolaProduct in positive_levels:
		_remember_product(assigned, product)
	for product: GondolaProduct in negative_levels:
		_remember_product(assigned, product)
	return assigned


func _remember_product(assigned: Array[GondolaProduct], product: GondolaProduct) -> void:
	if product == null or assigned.has(product):
		return
	assigned.append(product)


func _effective_seed() -> int:
	if not auto_vary_by_position:
		return layout_seed
	var pos_hash: int = (
		int(round(position.x * 10.0)) * 73856093
		^ int(round(position.y * 10.0)) * 19349663
		^ int(round(position.z * 10.0)) * 83492791
	)
	return layout_seed + pos_hash


func _face_token(negative: bool) -> String:
	return "Negative" if negative else "Positive"


func _gondola_span() -> float:
	return float(module_count - 1) * MODULE_SPACING


func _gondola_center_x() -> float:
	return _bay_x(0) - _gondola_span() * 0.5


func _bay_x(index: int) -> float:
	return -float(index) * MODULE_SPACING


func _level_heights() -> PackedFloat32Array:
	return PackedFloat32Array([0.101, 0.490, 0.905, 1.316])


func _token(source: String) -> String:
	var token := ""
	var capitalize_next := true
	for index: int in source.length():
		var character: String = source[index]
		var code: int = character.unicode_at(0)
		var is_digit: bool = code >= 48 and code <= 57
		var is_letter: bool = (code >= 65 and code <= 90) or (code >= 97 and code <= 122)
		if not is_digit and not is_letter:
			capitalize_next = true
			continue
		if capitalize_next and is_letter:
			token += character.to_upper()
			capitalize_next = false
		else:
			token += character
			capitalize_next = false
	return token if not token.is_empty() else "Product"
