@tool
class_name BoxGenerator
extends Node3D

## Generador modular y optimizado de cajas (Clusters, Pilas, Filas y Combinaciones).
## Soporta MultiMeshInstance3D con colisión estática fusionada para alto rendimiento,
## o instanciación de PackedScene con Object Pooling para cajas interactivas o con física.

enum GenerationMode {
	CLUSTER,
	STACK,
	ROW,
	ROW_OF_STACKS,
	CLUSTER_OF_STACKS,
	MIXED,
	RANDOM,
}

const DEFAULT_FALLBACK_SIZE := Vector3(0.8, 0.83, 0.8)
const MIN_VALID_DIMENSION := 0.05
const MAX_STRUCTURE_ATTEMPTS := 40
const MAX_CLUSTER_ATTEMPTS := 28
const MAX_STACK_SAFETY := 16
const MAX_BOXES_HARD_LIMIT := 2000
const ROTATION_SNAP_STEP_RAD := PI * 0.5
const STACK_JITTER_MAX_RATIO := 0.18
const SEED_PRIME_X := 73856093
const SEED_PRIME_Y := 19349663
const SEED_PRIME_Z := 83492791
const BASELINE_CELL_BOX_SPAN := 1.45
const BASELINE_FILL_DENSITY := 0.72
const BASELINE_STRUCTURES := 6.0
const GIZMO_COLOR := Color(0.95, 0.72, 0.22, 0.85)


class BoxPlacement:
	var transform: Transform3D
	var center: Vector3
	var size: Vector3
	var yaw: float
	var scale_factor: Vector3
	var color: Color
	var material_index: int
	var product_name: String
	var structure_id: int


class CollisionVolume:
	var center: Vector3
	var size: Vector3
	var yaw: float


class Footprint2D:
	var position: Vector2
	var half_extents: Vector2
	var structure_id: int


class VolumeProfile:
	var area_size: Vector3
	var max_boxes: int
	var total_structures: int
	var stack_min: int
	var stack_max: int
	var row_min: int
	var row_max: int
	var cluster_min: int
	var cluster_max: int
	var cluster_radius_xz: Vector2
	var min_structure_distance: float
	var cells_x: int
	var cells_z: int
	var cell_size: Vector2
	var target_columns_per_cell: int
	var max_footprint_size: Vector2


@export_group("Generation")
@export var generation_mode: GenerationMode = GenerationMode.MIXED:
	set(value):
		if generation_mode == value:
			return
		generation_mode = value
		_request_rebuild()

@export_range(1, 128, 1) var total_structures: int = 6:
	set(value):
		var next: int = clampi(value, 1, 128)
		if total_structures == next:
			return
		total_structures = next
		_request_rebuild()

@export_range(1, MAX_BOXES_HARD_LIMIT, 1) var max_total_boxes: int = 120:
	set(value):
		var next: int = clampi(value, 1, MAX_BOXES_HARD_LIMIT)
		if max_total_boxes == next:
			return
		max_total_boxes = next
		_request_rebuild()

@export var generation_area: Vector3 = Vector3(5.5, 2.6, 3.8):
	set(value):
		var next := Vector3(
			maxf(value.x, MIN_VALID_DIMENSION),
			maxf(value.y, MIN_VALID_DIMENSION),
			maxf(value.z, MIN_VALID_DIMENSION)
		)
		if generation_area.is_equal_approx(next):
			return
		generation_area = next
		_request_rebuild()

@export_range(0.0, 10.0, 0.05) var structure_min_distance: float = 0.95:
	set(value):
		var next: float = maxf(value, 0.0)
		if is_equal_approx(structure_min_distance, next):
			return
		structure_min_distance = next
		_request_rebuild()

@export var random_seed: int = 12345:
	set(value):
		if random_seed == value:
			return
		random_seed = value
		_request_rebuild()

@export var use_fixed_seed: bool = true:
	set(value):
		if use_fixed_seed == value:
			return
		use_fixed_seed = value
		_request_rebuild()

@export var auto_vary_by_position: bool = true:
	set(value):
		if auto_vary_by_position == value:
			return
		auto_vary_by_position = value
		_request_rebuild()

@export var use_child_areas: bool = false:
	set(value):
		if use_child_areas == value:
			return
		use_child_areas = value
		_request_rebuild()

@export var show_area_gizmo: bool = true:
	set(value):
		if show_area_gizmo == value:
			return
		show_area_gizmo = value
		_request_rebuild()

@export var adapt_to_scale: bool = true:
	set(value):
		if adapt_to_scale == value:
			return
		adapt_to_scale = value
		_request_rebuild()

@export_group("Stacks")
@export_range(1, MAX_STACK_SAFETY, 1) var stack_height_min: int = 2:
	set(value):
		var next: int = clampi(value, 1, MAX_STACK_SAFETY)
		if stack_height_min == next:
			return
		stack_height_min = next
		if stack_height_max < stack_height_min:
			stack_height_max = stack_height_min
		_request_rebuild()

@export_range(1, MAX_STACK_SAFETY, 1) var stack_height_max: int = 4:
	set(value):
		var next: int = clampi(value, 1, MAX_STACK_SAFETY)
		if stack_height_max == next:
			return
		stack_height_max = next
		if stack_height_min > stack_height_max:
			stack_height_min = stack_height_max
		_request_rebuild()

@export_range(0.0, 0.25, 0.005) var stack_offset_jitter: float = 0.035:
	set(value):
		var next: float = clampf(value, 0.0, 0.25)
		if is_equal_approx(stack_offset_jitter, next):
			return
		stack_offset_jitter = next
		_request_rebuild()

@export var taper_stacks: bool = true:
	set(value):
		if taper_stacks == value:
			return
		taper_stacks = value
		_request_rebuild()

@export_group("Rows")
@export_range(1, 32, 1) var row_length_min: int = 3:
	set(value):
		var next: int = clampi(value, 1, 32)
		if row_length_min == next:
			return
		row_length_min = next
		if row_length_max < row_length_min:
			row_length_max = row_length_min
		_request_rebuild()

@export_range(1, 32, 1) var row_length_max: int = 6:
	set(value):
		var next: int = clampi(value, 1, 32)
		if row_length_max == next:
			return
		row_length_max = next
		if row_length_min > row_length_max:
			row_length_min = row_length_max
		_request_rebuild()

@export var row_direction: Vector3 = Vector3.RIGHT:
	set(value):
		if row_direction.is_equal_approx(value):
			return
		row_direction = value
		_request_rebuild()

@export var randomize_row_direction: bool = false:
	set(value):
		if randomize_row_direction == value:
			return
		randomize_row_direction = value
		_request_rebuild()

@export_range(0.0, 0.3, 0.005) var row_lateral_jitter: float = 0.025:
	set(value):
		var next: float = clampf(value, 0.0, 0.3)
		if is_equal_approx(row_lateral_jitter, next):
			return
		row_lateral_jitter = next
		_request_rebuild()

@export_group("Clusters")
@export_range(1, 32, 1) var cluster_size_min: int = 4:
	set(value):
		var next: int = clampi(value, 1, 32)
		if cluster_size_min == next:
			return
		cluster_size_min = next
		if cluster_size_max < cluster_size_min:
			cluster_size_max = cluster_size_min
		_request_rebuild()

@export_range(1, 32, 1) var cluster_size_max: int = 8:
	set(value):
		var next: int = clampi(value, 1, 32)
		if cluster_size_max == next:
			return
		cluster_size_max = next
		if cluster_size_min > cluster_size_max:
			cluster_size_min = cluster_size_max
		_request_rebuild()

@export_range(0.2, 8.0, 0.05) var cluster_radius: float = 1.35:
	set(value):
		var next: float = maxf(value, 0.2)
		if is_equal_approx(cluster_radius, next):
			return
		cluster_radius = next
		_request_rebuild()

@export_range(0.0, 1.0, 0.05) var cluster_stack_chance: float = 0.35:
	set(value):
		var next: float = clampf(value, 0.0, 1.0)
		if is_equal_approx(cluster_stack_chance, next):
			return
		cluster_stack_chance = next
		_request_rebuild()

@export_group("Scale, Rotation & Spacing")
@export_range(0.05, 5.0, 0.01) var base_scale: float = 0.38:
	set(value):
		var next: float = clampf(value, 0.05, 5.0)
		if is_equal_approx(base_scale, next):
			return
		base_scale = next
		_request_rebuild()

@export var use_size_presets: bool = true:
	set(value):
		if use_size_presets == value:
			return
		use_size_presets = value
		_request_rebuild()

@export var size_presets: PackedVector3Array = PackedVector3Array([
	Vector3(0.78, 0.78, 0.78),
	Vector3(1.0, 1.0, 1.0),
	Vector3(1.2, 1.12, 1.18),
]):
	set(value):
		size_presets = value
		_request_rebuild()

@export var uniform_scale_variation: bool = true:
	set(value):
		if uniform_scale_variation == value:
			return
		uniform_scale_variation = value
		_request_rebuild()

@export var scale_min: Vector3 = Vector3(0.9, 0.9, 0.9):
	set(value):
		scale_min = value
		_request_rebuild()

@export var scale_max: Vector3 = Vector3(1.1, 1.1, 1.1):
	set(value):
		scale_max = value
		_request_rebuild()

@export_range(0.0, 2.0, 0.01) var box_spacing: float = 0.06:
	set(value):
		var next: float = maxf(value, 0.0)
		if is_equal_approx(box_spacing, next):
			return
		box_spacing = next
		_request_rebuild()

@export_range(0.0, 180.0, 0.5) var rotation_jitter_y: float = 12.0:
	set(value):
		var next: float = clampf(value, 0.0, 180.0)
		if is_equal_approx(rotation_jitter_y, next):
			return
		rotation_jitter_y = next
		_request_rebuild()

@export var snap_rotation_90: bool = true:
	set(value):
		if snap_rotation_90 == value:
			return
		snap_rotation_90 = value
		_request_rebuild()

@export_group("Visuals & Assets")
@export var box_mesh: Mesh:
	set(value):
		if box_mesh == value:
			return
		box_mesh = value
		_request_rebuild()

@export var box_scene: PackedScene:
	set(value):
		if box_scene == value:
			return
		box_scene = value
		clear_pool()
		_request_rebuild()

@export var material_override: Material:
	set(value):
		if material_override == value:
			return
		material_override = value
		_request_rebuild()

@export var material_variants: Array[Material] = []:
	set(value):
		material_variants = value
		_request_rebuild()

@export var enable_color_variation: bool = true:
	set(value):
		if enable_color_variation == value:
			return
		enable_color_variation = value
		_request_rebuild()

@export var color_palette: PackedColorArray = PackedColorArray([
	Color(1.0, 1.0, 1.0, 1.0),
	Color(1.08, 1.02, 0.93, 1.0),
	Color(0.93, 0.87, 0.79, 1.0),
	Color(0.85, 0.78, 0.70, 1.0),
	Color(1.04, 0.95, 0.84, 1.0),
]):
	set(value):
		color_palette = value
		_request_rebuild()

@export var product_names: PackedStringArray = PackedStringArray([
	"Coca-Cola 600 ml",
	"Sabritas",
	"Croquetas",
]):
	set(value):
		product_names = value
		_request_rebuild()

@export_group("Optimization & Physics")
@export var use_multimesh: bool = true:
	set(value):
		if use_multimesh == value:
			return
		use_multimesh = value
		_request_rebuild()

@export var generate_collision: bool = true:
	set(value):
		if generate_collision == value:
			return
		generate_collision = value
		_request_rebuild()

@export var merge_stack_collisions: bool = true:
	set(value):
		if merge_stack_collisions == value:
			return
		merge_stack_collisions = value
		_request_rebuild()

@export var cast_shadows: bool = true:
	set(value):
		if cast_shadows == value:
			return
		cast_shadows = value
		_request_rebuild()

@export_range(0.0, 200.0, 1.0) var visibility_distance: float = 35.0:
	set(value):
		var next: float = maxf(value, 0.0)
		if is_equal_approx(visibility_distance, next):
			return
		visibility_distance = next
		_request_rebuild()

@export var freeze_rigidbodies: bool = false:
	set(value):
		if freeze_rigidbodies == value:
			return
		freeze_rigidbodies = value
		_request_rebuild()

var _generated_root: Node3D
var _pool_root: Node3D
var _node_pool: Array[Node3D] = []
var _placements: Array[BoxPlacement] = []
var _collision_volumes: Array[CollisionVolume] = []
var _queued_frame: int = -1
var _last_observed_scale: Vector3 = Vector3.ONE
var _last_observed_position: Vector3 = Vector3.ZERO
var _active_max_boxes: int = 120


func _init() -> void:
	_on_script_ready.call_deferred()


func _ready() -> void:
	set_notify_transform(true)
	_last_observed_scale = scale
	_last_observed_position = position
	_request_rebuild()


func _enter_tree() -> void:
	set_notify_transform(true)
	_last_observed_scale = scale
	_last_observed_position = position
	_request_rebuild()


func _on_script_ready() -> void:
	_queued_frame = -1
	if not is_inside_tree():
		return
	set_notify_transform(true)
	_last_observed_scale = scale
	_last_observed_position = position
	if is_instance_valid(_generated_root):
		remove_child(_generated_root)
		_generated_root.free()
		_generated_root = null
	_rebuild()


func _exit_tree() -> void:
	_queued_frame = -1
	clear_pool()
	if is_instance_valid(_generated_root):
		_generated_root.free()
		_generated_root = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXTENSION_RELOADED:
		_request_rebuild()
	elif what == NOTIFICATION_TRANSFORM_CHANGED:
		var scale_changed: bool = not scale.is_equal_approx(_last_observed_scale)
		var pos_changed: bool = not position.is_equal_approx(_last_observed_position)
		if scale_changed or (auto_vary_by_position and pos_changed):
			_last_observed_scale = scale
			_last_observed_position = position
			_request_rebuild()


## Fuerza la regeneración inmediata de todas las cajas.
func generate_boxes() -> void:
	_rebuild()


## Libera todos los nodos almacenados en el Object Pool.
func clear_pool() -> void:
	for node: Node3D in _node_pool:
		if is_instance_valid(node):
			node.free()
	_node_pool.clear()
	if is_instance_valid(_pool_root):
		_pool_root.free()
		_pool_root = null


## Devuelve la cantidad total de cajas generadas en la última ejecución.
func get_generated_box_count() -> int:
	return _placements.size()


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
	_last_observed_scale = scale
	_last_observed_position = position

	_ensure_containers()
	_clear_visual_outputs()
	_placements.clear()
	_collision_volumes.clear()

	var active_mesh: Mesh = _resolve_active_mesh()
	var metrics: Dictionary = _compute_asset_metrics(active_mesh)
	var base_seed: int = _effective_seed() if use_fixed_seed else int(Time.get_ticks_usec())

	var sub_areas: Array[Dictionary] = _collect_generation_volumes()
	_active_max_boxes = max_total_boxes
	for area_idx: int in sub_areas.size():
		var area_spec: Dictionary = sub_areas[area_idx]
		var profile: VolumeProfile = _compute_volume_profile(area_spec["size"], metrics)
		_active_max_boxes = maxi(_active_max_boxes, profile.max_boxes)
		if _placements.size() >= _active_max_boxes:
			break
		_generate_in_volume(base_seed, area_spec, profile, metrics, area_idx)

	if use_multimesh:
		_deactivate_all_pooled_nodes()
		_build_multimesh_batches(active_mesh)
		if generate_collision:
			_build_static_collisions()
	else:
		_build_pooled_scene_instances(active_mesh, metrics)

	if Engine.is_editor_hint() and show_area_gizmo and not use_child_areas:
		_build_area_gizmo()


func _ensure_containers() -> void:
	if not is_instance_valid(_generated_root):
		for child: Node in get_children(true):
			if child.has_meta(&"generated_boxes"):
				remove_child(child)
				child.free()
		_generated_root = Node3D.new()
		_generated_root.name = "Generated"
		_generated_root.set_meta(&"generated_boxes", true)
		add_child(_generated_root, false, Node.INTERNAL_MODE_BACK)

	if not is_instance_valid(_pool_root):
		for child: Node in get_children(true):
			if child.has_meta(&"box_pool"):
				remove_child(child)
				child.free()
		_pool_root = Node3D.new()
		_pool_root.name = "BoxPool"
		_pool_root.set_meta(&"box_pool", true)
		add_child(_pool_root, false, Node.INTERNAL_MODE_BACK)

	var container_scale: Vector3 = _inverse_node_scale() if adapt_to_scale else Vector3.ONE
	_generated_root.scale = container_scale
	_pool_root.scale = container_scale


func _safe_node_scale() -> Vector3:
	return Vector3(
		maxf(absf(scale.x), MIN_VALID_DIMENSION),
		maxf(absf(scale.y), MIN_VALID_DIMENSION),
		maxf(absf(scale.z), MIN_VALID_DIMENSION)
	)


func _inverse_node_scale() -> Vector3:
	var sx: float = scale.x if absf(scale.x) >= MIN_VALID_DIMENSION else MIN_VALID_DIMENSION
	var sy: float = scale.y if absf(scale.y) >= MIN_VALID_DIMENSION else MIN_VALID_DIMENSION
	var sz: float = scale.z if absf(scale.z) >= MIN_VALID_DIMENSION else MIN_VALID_DIMENSION
	return Vector3(1.0 / sx, 1.0 / sy, 1.0 / sz)


func _effective_generation_area() -> Vector3:
	if not adapt_to_scale:
		return generation_area
	var node_scale: Vector3 = _safe_node_scale()
	return Vector3(
		maxf(generation_area.x * node_scale.x, MIN_VALID_DIMENSION),
		maxf(generation_area.y * node_scale.y, MIN_VALID_DIMENSION),
		maxf(generation_area.z * node_scale.z, MIN_VALID_DIMENSION)
	)


func _clear_visual_outputs() -> void:
	if not is_instance_valid(_generated_root):
		return
	var stale: Array[Node] = []
	for child: Node in _generated_root.get_children():
		stale.append(child)
	for child: Node in stale:
		_generated_root.remove_child(child)
		child.free()


func _resolve_active_mesh() -> Mesh:
	if box_mesh != null:
		return box_mesh
	var fallback_node := get_node_or_null("Box") as MeshInstance3D
	if fallback_node != null and fallback_node.mesh != null:
		return fallback_node.mesh
	var procedural := BoxMesh.new()
	procedural.size = DEFAULT_FALLBACK_SIZE
	return procedural


## Calcula el tamaño base y el centro inferior geométrico de la malla/escena
## para corregir pivotes descentrados y alinear siempre las cajas al suelo.
func _compute_asset_metrics(active_mesh: Mesh) -> Dictionary:
	var aabb: AABB = active_mesh.get_aabb()
	var raw_size := Vector3(
		maxf(aabb.size.x, MIN_VALID_DIMENSION),
		maxf(aabb.size.y, MIN_VALID_DIMENSION),
		maxf(aabb.size.z, MIN_VALID_DIMENSION)
	)
	var raw_bottom_center := Vector3(
		aabb.position.x + aabb.size.x * 0.5,
		aabb.position.y,
		aabb.position.z + aabb.size.z * 0.5
	)

	var scene_raw_size: Vector3 = raw_size
	var scene_bottom_center: Vector3 = raw_bottom_center
	if not use_multimesh and box_scene != null:
		var sample: Node3D = _acquire_sample_instance()
		if sample != null:
			var sample_bounds: AABB = _extract_node_aabb(sample)
			if sample_bounds.size.length_squared() > MIN_VALID_DIMENSION:
				scene_raw_size = Vector3(
					maxf(sample_bounds.size.x, MIN_VALID_DIMENSION),
					maxf(sample_bounds.size.y, MIN_VALID_DIMENSION),
					maxf(sample_bounds.size.z, MIN_VALID_DIMENSION)
				)
				scene_bottom_center = Vector3(
					sample_bounds.position.x + sample_bounds.size.x * 0.5,
					sample_bounds.position.y,
					sample_bounds.position.z + sample_bounds.size.z * 0.5
				)
			sample.free()

	return {
		"mesh_raw_size": raw_size,
		"mesh_bottom_center": raw_bottom_center,
		"scene_raw_size": scene_raw_size,
		"scene_bottom_center": scene_bottom_center,
	}


func _acquire_sample_instance() -> Node3D:
	if not _node_pool.is_empty() and is_instance_valid(_node_pool[0]):
		var duplicate_node := box_scene.instantiate() as Node3D
		return duplicate_node
	if box_scene != null:
		return box_scene.instantiate() as Node3D
	return null


func _extract_node_aabb(root: Node3D) -> AABB:
	for child: Node in root.get_children():
		if child is CollisionShape3D:
			var col := child as CollisionShape3D
			if col.shape is BoxShape3D:
				var box_shape := col.shape as BoxShape3D
				var half: Vector3 = box_shape.size * 0.5
				return AABB(col.position - half, box_shape.size)
	for child: Node in root.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh != null:
				return mi.transform * mi.mesh.get_aabb()
	return AABB(-DEFAULT_FALLBACK_SIZE * 0.5, DEFAULT_FALLBACK_SIZE)


func _collect_generation_volumes() -> Array[Dictionary]:
	var volumes: Array[Dictionary] = []
	var node_scale: Vector3 = _safe_node_scale() if adapt_to_scale else Vector3.ONE
	if use_child_areas:
		for child: Node in get_children():
			if child == _generated_root or child == _pool_root:
				continue
			if child.has_meta(&"generated_boxes") or child.has_meta(&"box_pool"):
				continue
			if child is Node3D and not (child is MeshInstance3D):
				var area_node := child as Node3D
				var area_extents := Vector3(
					maxf(absf(area_node.scale.x) * node_scale.x, MIN_VALID_DIMENSION),
					maxf(absf(area_node.scale.y) * node_scale.y, MIN_VALID_DIMENSION),
					maxf(absf(area_node.scale.z) * node_scale.z, MIN_VALID_DIMENSION)
				)
				var unscaled_basis: Basis = area_node.transform.basis.orthonormalized()
				var scaled_pos: Vector3 = area_node.position * node_scale
				var floor_origin: Vector3 = scaled_pos - Vector3(0.0, area_extents.y * 0.5, 0.0)
				for sub_child: Node in area_node.get_children():
					if sub_child is MeshInstance3D:
						(sub_child as MeshInstance3D).visible = Engine.is_editor_hint() and show_area_gizmo
				volumes.append({
					"transform": Transform3D(unscaled_basis, floor_origin),
					"size": area_extents,
				})
	if volumes.is_empty():
		var placeholder := get_node_or_null("Box") as MeshInstance3D
		if placeholder != null:
			placeholder.visible = false
		volumes.append({
			"transform": Transform3D.IDENTITY,
			"size": _effective_generation_area(),
		})
	return volumes


func _compute_volume_profile(area_size: Vector3, metrics: Dictionary) -> VolumeProfile:
	var profile := VolumeProfile.new()
	profile.area_size = area_size

	if not adapt_to_scale:
		profile.max_boxes = max_total_boxes
		profile.total_structures = total_structures
		profile.stack_min = stack_height_min
		profile.stack_max = stack_height_max
		profile.row_min = row_length_min
		profile.row_max = row_length_max
		profile.cluster_min = cluster_size_min
		profile.cluster_max = cluster_size_max
		profile.cluster_radius_xz = Vector2(cluster_radius, cluster_radius)
		profile.min_structure_distance = structure_min_distance
		profile.cells_x = 1
		profile.cells_z = 1
		profile.cell_size = Vector2(area_size.x, area_size.z)
		profile.target_columns_per_cell = 0
		profile.max_footprint_size = Vector2(area_size.x, area_size.z)
		return profile

	var raw_size: Vector3 = metrics["mesh_raw_size"]
	var unit_box: Vector3 = raw_size * base_scale
	var step_x: float = maxf(unit_box.x + box_spacing, MIN_VALID_DIMENSION)
	var step_z: float = maxf(unit_box.z + box_spacing, MIN_VALID_DIMENSION)
	var step_y: float = maxf(unit_box.y, MIN_VALID_DIMENSION)

	var fit_x: float = area_size.x / step_x
	var fit_z: float = area_size.z / step_z
	var fit_y: float = area_size.y / step_y

	var slot_cols_x: int = maxi(1, roundi(fit_x))
	var slot_cols_z: int = maxi(1, roundi(fit_z))
	var max_cols_x: int = maxi(slot_cols_x, int(floor(fit_x + 0.25)))
	var max_cols_z: int = maxi(slot_cols_z, int(floor(fit_z + 0.25)))
	var max_layers_y: int = clampi(int(floor(fit_y + 0.15)), 1, MAX_STACK_SAFETY)
	var max_floor_capacity: int = maxi(1, max_cols_x * max_cols_z)

	var slot_w_x: float = area_size.x / float(slot_cols_x)
	var slot_w_z: float = area_size.z / float(slot_cols_z)

	var user_density_mult: float = clampf(float(total_structures) / BASELINE_STRUCTURES, 0.25, 3.0)
	var cell_box_span: float = maxf(BASELINE_CELL_BOX_SPAN / sqrt(user_density_mult), 1.0)
	profile.cells_x = clampi(roundi(fit_x / cell_box_span), 1, mini(32, max_cols_x))
	profile.cells_z = clampi(roundi(fit_z / cell_box_span), 1, mini(32, max_cols_z))
	if slot_cols_x == 2 and profile.cells_x < 2:
		profile.cells_x = 2
	if slot_cols_z == 2 and profile.cells_z < 2:
		profile.cells_z = 2
	profile.total_structures = profile.cells_x * profile.cells_z
	profile.cell_size = Vector2(
		area_size.x / float(profile.cells_x),
		area_size.z / float(profile.cells_z)
	)
	var bound_w_x: float = minf(slot_w_x, profile.cell_size.x)
	var bound_w_z: float = minf(slot_w_z, profile.cell_size.y)
	profile.max_footprint_size = Vector2(
		maxf(bound_w_x - box_spacing * 1.6, MIN_VALID_DIMENSION),
		maxf(bound_w_z - box_spacing * 1.6, MIN_VALID_DIMENSION)
	)

	var scale_y: float = area_size.y / maxf(generation_area.y, MIN_VALID_DIMENSION)
	var target_max_h: int = roundi(maxf(float(stack_height_max) * scale_y, float(max_layers_y) * 0.72))
	profile.stack_max = clampi(target_max_h, 1, max_layers_y)
	var min_ratio: float = float(stack_height_min) / float(maxi(stack_height_max, 1))
	profile.stack_min = clampi(roundi(float(profile.stack_max) * min_ratio), 1, profile.stack_max)

	var cell_cols_x: int = maxi(1, int(floor((profile.cell_size.x * 1.35 + box_spacing) / step_x)))
	var cell_cols_z: int = maxi(1, int(floor((profile.cell_size.y * 1.35 + box_spacing) / step_z)))
	var max_row_cols: int = clampi(maxi(cell_cols_x, cell_cols_z), 1, maxi(max_cols_x, max_cols_z))
	var eff_row_max_base: int = maxi(row_length_max, 4) if row_length_max <= 1 else row_length_max
	var eff_row_min_base: int = maxi(row_length_min, 2) if row_length_min <= 1 else row_length_min
	profile.row_max = clampi(mini(eff_row_max_base, max_row_cols), 1, 32)
	profile.row_min = clampi(mini(eff_row_min_base, profile.row_max), 1, profile.row_max)

	var fill_ratio: float = clampf(BASELINE_FILL_DENSITY * sqrt(user_density_mult), 0.3, 0.85)
	var cell_cap: int = clampi(
		roundi((profile.cell_size.x / step_x) * (profile.cell_size.y / step_z) * fill_ratio),
		1,
		mini(24, max_floor_capacity)
	)
	profile.target_columns_per_cell = cell_cap
	profile.cluster_max = clampi(mini(maxi(cluster_size_max, cell_cap), cell_cap), 1, 32)
	profile.cluster_min = clampi(mini(cluster_size_min, profile.cluster_max), 1, profile.cluster_max)
	profile.cluster_radius_xz = Vector2(
		clampf(minf(cluster_radius, profile.cell_size.x * 0.55), step_x * 0.35, maxf(area_size.x * 0.46, step_x * 0.35)),
		clampf(minf(cluster_radius, profile.cell_size.y * 0.55), step_z * 0.35, maxf(area_size.z * 0.46, step_z * 0.35))
	)

	var min_cell_dim: float = minf(profile.cell_size.x, profile.cell_size.y)
	profile.min_structure_distance = minf(structure_min_distance, min_cell_dim * 0.45)

	var base_vol_ratio: float = (area_size.x * area_size.y * area_size.z) / maxf(
		generation_area.x * generation_area.y * generation_area.z,
		MIN_VALID_DIMENSION
	)
	var estimated_needed: int = profile.total_structures * maxi(cell_cap, profile.row_max) * profile.stack_max
	profile.max_boxes = clampi(
		maxi(roundi(float(max_total_boxes) * base_vol_ratio), estimated_needed),
		1,
		MAX_BOXES_HARD_LIMIT
	)
	return profile


func _generate_in_volume(
	base_seed: int,
	area_spec: Dictionary,
	profile: VolumeProfile,
	metrics: Dictionary,
	volume_index: int
) -> void:
	var volume_transform: Transform3D = area_spec["transform"]
	var occupied: Array[Footprint2D] = []
	var structure_centers: Array[Vector2] = []
	var cells: Array[Dictionary] = _build_ordered_cells(profile)

	for s_idx: int in cells.size():
		if _placements.size() >= _active_max_boxes:
			break
		var cell_info: Dictionary = cells[s_idx]
		var gx: int = cell_info["gx"]
		var gz: int = cell_info["gz"]
		var cell_rect: Rect2 = cell_info["rect"]
		var structure_id: int = volume_index * 10000 + s_idx

		var cell_rng := RandomNumberGenerator.new()
		cell_rng.seed = (
			base_seed
			+ volume_index * 1000003
			+ gx * SEED_PRIME_X
			+ gz * SEED_PRIME_Z
			+ s_idx * SEED_PRIME_Y
		)
		var occupied_before: int = occupied.size()
		var mode_index: int = posmod(gx * 3 + gz * 5 + s_idx, 5)
		var mode: GenerationMode = _resolve_structure_mode(cell_rng, mode_index)
		match mode:
			GenerationMode.STACK:
				_generate_stack_structure(
					cell_rng,
					volume_transform,
					profile,
					cell_rect,
					metrics,
					occupied,
					structure_centers,
					structure_id
				)
			GenerationMode.ROW:
				_generate_row_structure(
					cell_rng,
					volume_transform,
					profile,
					cell_rect,
					metrics,
					occupied,
					structure_centers,
					structure_id,
					false
				)
			GenerationMode.ROW_OF_STACKS:
				_generate_row_structure(
					cell_rng,
					volume_transform,
					profile,
					cell_rect,
					metrics,
					occupied,
					structure_centers,
					structure_id,
					true
				)
			GenerationMode.CLUSTER:
				_generate_cluster_structure(
					cell_rng,
					volume_transform,
					profile,
					cell_rect,
					metrics,
					occupied,
					structure_centers,
					structure_id,
					false
				)
			GenerationMode.CLUSTER_OF_STACKS:
				_generate_cluster_structure(
					cell_rng,
					volume_transform,
					profile,
					cell_rect,
					metrics,
					occupied,
					structure_centers,
					structure_id,
					true
				)

		var placed_cols: int = occupied.size() - occupied_before
		if adapt_to_scale and placed_cols < profile.target_columns_per_cell:
			_fill_cell_remaining_columns(
				cell_rng,
				volume_transform,
				profile,
				cell_rect,
				metrics,
				occupied,
				structure_centers,
				structure_id,
				profile.target_columns_per_cell - placed_cols
			)


func _fill_cell_remaining_columns(
	rng: RandomNumberGenerator,
	volume_transform: Transform3D,
	profile: VolumeProfile,
	cell_rect: Rect2,
	metrics: Dictionary,
	occupied: Array[Footprint2D],
	structure_centers: Array[Vector2],
	structure_id: int,
	remaining_columns: int
) -> void:
	var area_size: Vector3 = profile.area_size
	var raw_size: Vector3 = metrics["mesh_raw_size"]

	for extra_i: int in remaining_columns:
		if _placements.size() >= _active_max_boxes:
			break
		var should_stack: bool = profile.stack_max > 1 and rng.randf() < 0.65
		var height_count: int = rng.randi_range(profile.stack_min, profile.stack_max) if should_stack else 1
		var scales: Array[Vector3] = _sample_stack_scales(rng, height_count, profile, raw_size)
		var base_box_size: Vector3 = raw_size * base_scale * scales[0]
		var base_yaw: float = _sample_base_yaw(rng)
		var half_extents: Vector2 = _rotated_xz_half_extents(base_box_size, base_yaw)

		var candidate: Vector2 = _find_free_structure_origin(
			rng,
			profile,
			cell_rect,
			half_extents,
			occupied,
			structure_centers,
			-1
		)
		if is_nan(candidate.x):
			continue

		_build_vertical_column(
			rng,
			volume_transform,
			candidate,
			base_yaw,
			scales,
			area_size,
			metrics,
			occupied,
			structure_id
		)


func _build_ordered_cells(profile: VolumeProfile) -> Array[Dictionary]:
	var cells: Array[Dictionary] = []
	var area_size: Vector3 = profile.area_size
	var half_x: float = area_size.x * 0.5
	var half_z: float = area_size.z * 0.5
	var center_ix: int = int(profile.cells_x / 2)
	var center_iz: int = int(profile.cells_z / 2)

	for iz: int in profile.cells_z:
		for ix: int in profile.cells_x:
			var gx: int = ix - center_ix
			var gz: int = iz - center_iz
			var pos_x: float = -half_x + float(ix) * profile.cell_size.x
			var pos_z: float = -half_z + float(iz) * profile.cell_size.y
			var rect := Rect2(Vector2(pos_x, pos_z), profile.cell_size)
			var dist_sq: float = float(gx * gx + gz * gz)
			cells.append({
				"gx": gx,
				"gz": gz,
				"rect": rect,
				"dist_sq": dist_sq,
			})

	cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da: float = a["dist_sq"]
		var db: float = b["dist_sq"]
		if not is_equal_approx(da, db):
			return da < db
		var gza: int = a["gz"]
		var gzb: int = b["gz"]
		if gza != gzb:
			return gza < gzb
		var gxa: int = a["gx"]
		var gxb: int = b["gx"]
		return gxa < gxb
	)
	return cells


func _resolve_structure_mode(rng: RandomNumberGenerator, structure_index: int) -> GenerationMode:
	match generation_mode:
		GenerationMode.MIXED:
			var cycle: Array[GenerationMode] = [
				GenerationMode.ROW_OF_STACKS,
				GenerationMode.CLUSTER,
				GenerationMode.STACK,
				GenerationMode.ROW,
				GenerationMode.CLUSTER_OF_STACKS,
			]
			return cycle[posmod(structure_index, cycle.size())]
		GenerationMode.RANDOM:
			var options: Array[GenerationMode] = [
				GenerationMode.CLUSTER,
				GenerationMode.STACK,
				GenerationMode.ROW,
				GenerationMode.ROW_OF_STACKS,
				GenerationMode.CLUSTER_OF_STACKS,
			]
			return options[rng.randi_range(0, options.size() - 1)]
		_:
			return generation_mode


func _generate_stack_structure(
	rng: RandomNumberGenerator,
	volume_transform: Transform3D,
	profile: VolumeProfile,
	cell_rect: Rect2,
	metrics: Dictionary,
	occupied: Array[Footprint2D],
	structure_centers: Array[Vector2],
	structure_id: int
) -> void:
	var area_size: Vector3 = profile.area_size
	var raw_size: Vector3 = metrics["mesh_raw_size"]
	var stack_columns: int = rng.randi_range(1, clampi(profile.cluster_min, 1, 3)) if adapt_to_scale else 1

	for col_i: int in stack_columns:
		if _placements.size() >= _active_max_boxes:
			break
		var height_count: int = rng.randi_range(profile.stack_min, profile.stack_max)
		var scales: Array[Vector3] = _sample_stack_scales(rng, height_count, profile, raw_size)
		var base_box_size: Vector3 = raw_size * base_scale * scales[0]
		var base_yaw: float = _sample_base_yaw(rng)
		var half_extents: Vector2 = _rotated_xz_half_extents(base_box_size, base_yaw)

		var sub_id: int = structure_id if col_i == 0 else -1
		var candidate: Vector2 = _find_free_structure_origin(
			rng,
			profile,
			cell_rect,
			half_extents,
			occupied,
			structure_centers,
			sub_id
		)
		if is_nan(candidate.x):
			continue

		if col_i == 0:
			structure_centers.append(candidate)
		_build_vertical_column(
			rng,
			volume_transform,
			candidate,
			base_yaw,
			scales,
			area_size,
			metrics,
			occupied,
			structure_id
		)


func _generate_row_structure(
	rng: RandomNumberGenerator,
	volume_transform: Transform3D,
	profile: VolumeProfile,
	cell_rect: Rect2,
	metrics: Dictionary,
	occupied: Array[Footprint2D],
	structure_centers: Array[Vector2],
	structure_id: int,
	allow_stacks: bool
) -> void:
	var area_size: Vector3 = profile.area_size
	var dir_2d: Vector2 = _resolve_row_direction_2d(rng, area_size)
	var perp_2d := Vector2(-dir_2d.y, dir_2d.x)
	var row_yaw: float = atan2(-dir_2d.y, dir_2d.x)
	var raw_size: Vector3 = metrics["mesh_raw_size"]
	var unit_step: float = maxf((raw_size.x + raw_size.z) * 0.5 * base_scale + box_spacing, MIN_VALID_DIMENSION)
	var span_along_dir: float = minf(
		area_size.x / maxf(absf(dir_2d.x), 0.001),
		area_size.z / maxf(absf(dir_2d.y), 0.001)
	)
	var max_fit_dir: int = clampi(int(floor((span_along_dir + box_spacing) / unit_step)), 1, 32)
	var eff_max: int = mini(profile.row_max, max_fit_dir)
	var eff_min: int = mini(profile.row_min, eff_max)
	var length_count: int = rng.randi_range(eff_min, eff_max)

	var column_scales: Array[Array] = []
	var column_extents: Array[Vector2] = []

	for idx: int in length_count:
		var should_stack: bool = allow_stacks or (adapt_to_scale and profile.stack_max > 1 and rng.randf() < 0.45)
		var col_height: int = rng.randi_range(profile.stack_min, profile.stack_max) if should_stack else 1
		var scales: Array[Vector3] = _sample_stack_scales(rng, col_height, profile, raw_size)
		column_scales.append(scales)
		var base_size: Vector3 = raw_size * base_scale * scales[0]
		var ext: Vector2 = _rotated_xz_half_extents(base_size, row_yaw)
		column_extents.append(ext)

	var active_len: int = length_count
	var row_center := Vector2(NAN, NAN)
	var total_span: float = 0.0

	while active_len >= 1:
		total_span = 0.0
		var max_perp_half: float = 0.0
		for idx: int in active_len:
			var ext: Vector2 = column_extents[idx]
			var along_half: float = absf(dir_2d.x) * ext.x + absf(dir_2d.y) * ext.y
			var perp_half: float = absf(perp_2d.x) * ext.x + absf(perp_2d.y) * ext.y
			max_perp_half = maxf(max_perp_half, perp_half)
			total_span += along_half * 2.0
			if idx > 0:
				total_span += box_spacing

		var row_bounds_half := Vector2(
			absf(dir_2d.x) * (total_span * 0.5) + absf(perp_2d.x) * max_perp_half,
			absf(dir_2d.y) * (total_span * 0.5) + absf(perp_2d.y) * max_perp_half
		)
		row_center = _find_free_structure_origin(
			rng,
			profile,
			cell_rect,
			row_bounds_half,
			occupied,
			structure_centers,
			structure_id
		)
		if not is_nan(row_center.x):
			break
		active_len -= 1

	if is_nan(row_center.x):
		return

	structure_centers.append(row_center)
	var cursor: float = -total_span * 0.5

	for idx: int in active_len:
		if _placements.size() >= _active_max_boxes:
			break
		var scales: Array[Vector3] = column_scales[idx]
		var ext: Vector2 = column_extents[idx]
		var along_half: float = absf(dir_2d.x) * ext.x + absf(dir_2d.y) * ext.y
		cursor += along_half
		var lat_offset: float = rng.randf_range(-row_lateral_jitter, row_lateral_jitter)
		var col_pos: Vector2 = row_center + dir_2d * cursor + perp_2d * lat_offset

		if _can_place_footprint(col_pos, ext, area_size, occupied, -1):
			_build_vertical_column(
				rng,
				volume_transform,
				col_pos,
				row_yaw,
				scales,
				area_size,
				metrics,
				occupied,
				structure_id
			)
		cursor += along_half + box_spacing + rng.randf_range(0.0, box_spacing * 0.25)


func _generate_cluster_structure(
	rng: RandomNumberGenerator,
	volume_transform: Transform3D,
	profile: VolumeProfile,
	cell_rect: Rect2,
	metrics: Dictionary,
	occupied: Array[Footprint2D],
	structure_centers: Array[Vector2],
	structure_id: int,
	allow_stacks: bool
) -> void:
	var area_size: Vector3 = profile.area_size
	var cluster_count: int = rng.randi_range(profile.cluster_min, profile.cluster_max)
	var raw_size: Vector3 = metrics["mesh_raw_size"]
	var avg_half := Vector2(
		minf(raw_size.x * base_scale, profile.max_footprint_size.x) * 0.5,
		minf(raw_size.z * base_scale, profile.max_footprint_size.y) * 0.5
	)

	var cluster_center: Vector2 = _find_free_structure_origin(
		rng,
		profile,
		cell_rect,
		avg_half,
		occupied,
		structure_centers,
		structure_id
	)
	if is_nan(cluster_center.x):
		return

	structure_centers.append(cluster_center)
	var eff_stack_chance: float = (
		maxf(cluster_stack_chance, 0.45)
		if (adapt_to_scale and profile.stack_max > 1)
		else cluster_stack_chance
	)

	for item_idx: int in cluster_count:
		if _placements.size() >= _active_max_boxes:
			break
		var should_stack: bool = allow_stacks or (rng.randf() < eff_stack_chance)
		var col_height: int = (
			rng.randi_range(profile.stack_min, profile.stack_max)
			if should_stack
			else 1
		)
		var scales: Array[Vector3] = _sample_stack_scales(rng, col_height, profile, raw_size)
		var base_yaw: float = _sample_base_yaw(rng)
		var base_size: Vector3 = raw_size * base_scale * scales[0]
		var ext: Vector2 = _rotated_xz_half_extents(base_size, base_yaw)

		var placed_pos := Vector2(NAN, NAN)
		if item_idx == 0 and _can_place_footprint(cluster_center, ext, area_size, occupied, -1):
			placed_pos = cluster_center
		else:
			var min_cx: float = minf(cell_rect.position.x + ext.x, cell_rect.get_center().x)
			var max_cx: float = maxf(cell_rect.end.x - ext.x, cell_rect.get_center().x)
			var min_cz: float = minf(cell_rect.position.y + ext.y, cell_rect.get_center().y)
			var max_cz: float = maxf(cell_rect.end.y - ext.y, cell_rect.get_center().y)
			for attempt: int in MAX_CLUSTER_ATTEMPTS:
				var angle: float = rng.randf_range(0.0, TAU)
				var radius_ratio: float = sqrt(rng.randf())
				var offset := Vector2(
					cos(angle) * profile.cluster_radius_xz.x * radius_ratio,
					sin(angle) * profile.cluster_radius_xz.y * radius_ratio
				)
				var candidate: Vector2 = cluster_center + offset
				if attempt < int(MAX_CLUSTER_ATTEMPTS * 0.75):
					candidate.x = clampf(candidate.x, min_cx, max_cx)
					candidate.y = clampf(candidate.y, min_cz, max_cz)
				if _can_place_footprint(candidate, ext, area_size, occupied, -1):
					placed_pos = candidate
					break

		if not is_nan(placed_pos.x):
			_build_vertical_column(
				rng,
				volume_transform,
				placed_pos,
				base_yaw,
				scales,
				area_size,
				metrics,
				occupied,
				structure_id
			)


func _build_vertical_column(
	rng: RandomNumberGenerator,
	volume_transform: Transform3D,
	floor_xz: Vector2,
	base_yaw: float,
	scales: Array[Vector3],
	area_size: Vector3,
	metrics: Dictionary,
	occupied: Array[Footprint2D],
	structure_id: int
) -> void:
	if scales.is_empty() or _placements.size() >= _active_max_boxes:
		return

	var max_height: float = area_size.y
	var raw_size: Vector3 = metrics["mesh_raw_size"]
	var raw_bottom_center: Vector3 = metrics["mesh_bottom_center"]
	var base_box_size: Vector3 = raw_size * base_scale * scales[0]
	var base_extents: Vector2 = _rotated_xz_half_extents(base_box_size, base_yaw)

	var fp := Footprint2D.new()
	fp.position = floor_xz
	fp.half_extents = base_extents
	fp.structure_id = structure_id
	occupied.append(fp)

	var current_y: float = 0.0
	var max_col_size_x: float = 0.0
	var max_col_size_z: float = 0.0
	var placed_in_column: int = 0

	for level: int in scales.size():
		if _placements.size() >= _active_max_boxes:
			break
		var scale_factor: Vector3 = scales[level]
		var total_scale: Vector3 = scale_factor * base_scale
		var box_size: Vector3 = raw_size * total_scale

		if level == 0 and adapt_to_scale:
			var clamp_x: float = area_size.x / maxf(box_size.x, MIN_VALID_DIMENSION)
			var clamp_y: float = max_height / maxf(box_size.y, MIN_VALID_DIMENSION)
			var clamp_z: float = area_size.z / maxf(box_size.z, MIN_VALID_DIMENSION)
			var fit_clamp: float = minf(1.0, minf(clamp_x, minf(clamp_y, clamp_z)))
			if fit_clamp < 1.0:
				total_scale *= fit_clamp
				box_size *= fit_clamp
				scale_factor *= fit_clamp

		if level > 0 and (current_y + box_size.y > max_height):
			break

		var jitter_limit: float = minf(
			stack_offset_jitter,
			minf(box_size.x, box_size.z) * STACK_JITTER_MAX_RATIO
		)
		var offset_x: float = 0.0 if level == 0 else rng.randf_range(-jitter_limit, jitter_limit)
		var offset_z: float = 0.0 if level == 0 else rng.randf_range(-jitter_limit, jitter_limit)
		var yaw_jitter: float = deg_to_rad(rng.randf_range(-rotation_jitter_y, rotation_jitter_y))
		var final_yaw: float = base_yaw + yaw_jitter

		var local_basis: Basis = Basis(Vector3.UP, final_yaw) * Basis.from_scale(total_scale)
		var local_bottom_target := Vector3(floor_xz.x + offset_x, current_y, floor_xz.y + offset_z)
		var local_origin: Vector3 = local_bottom_target - (local_basis * raw_bottom_center)
		var local_xform := Transform3D(local_basis, local_origin)

		var placement := BoxPlacement.new()
		placement.transform = volume_transform * local_xform
		placement.center = volume_transform * (local_bottom_target + Vector3(0.0, box_size.y * 0.5, 0.0))
		placement.size = box_size
		placement.yaw = final_yaw + volume_transform.basis.get_euler().y
		placement.scale_factor = scale_factor
		placement.color = _sample_color(rng)
		placement.material_index = _sample_material_index(rng)
		placement.product_name = _sample_product_name(rng)
		placement.structure_id = structure_id
		_placements.append(placement)

		max_col_size_x = maxf(max_col_size_x, box_size.x)
		max_col_size_z = maxf(max_col_size_z, box_size.z)
		current_y += box_size.y
		placed_in_column += 1

		if not merge_stack_collisions:
			var single_col := CollisionVolume.new()
			single_col.center = placement.center
			single_col.size = box_size
			single_col.yaw = placement.yaw
			_collision_volumes.append(single_col)

	if merge_stack_collisions and placed_in_column > 0:
		var merged_col := CollisionVolume.new()
		var local_col_center := Vector3(floor_xz.x, current_y * 0.5, floor_xz.y)
		merged_col.center = volume_transform * local_col_center
		merged_col.size = Vector3(max_col_size_x, current_y, max_col_size_z)
		merged_col.yaw = base_yaw + volume_transform.basis.get_euler().y
		_collision_volumes.append(merged_col)


func _find_free_structure_origin(
	rng: RandomNumberGenerator,
	profile: VolumeProfile,
	cell_rect: Rect2,
	half_extents: Vector2,
	occupied: Array[Footprint2D],
	structure_centers: Array[Vector2],
	structure_id: int
) -> Vector2:
	var area_size: Vector3 = profile.area_size
	var half_area_x: float = area_size.x * 0.5
	var half_area_z: float = area_size.z * 0.5
	var global_limit_x: float = maxf(half_area_x - half_extents.x, 0.0)
	var global_limit_z: float = maxf(half_area_z - half_extents.y, 0.0)

	var border_pad: float = box_spacing * 0.55
	var pad_left: float = border_pad if cell_rect.position.x > -half_area_x + 0.01 else 0.0
	var pad_right: float = border_pad if cell_rect.end.x < half_area_x - 0.01 else 0.0
	var pad_top: float = border_pad if cell_rect.position.y > -half_area_z + 0.01 else 0.0
	var pad_bottom: float = border_pad if cell_rect.end.y < half_area_z - 0.01 else 0.0

	var cell_min_x: float = clampf(cell_rect.position.x + pad_left + half_extents.x, -global_limit_x, global_limit_x)
	var cell_max_x: float = clampf(cell_rect.end.x - pad_right - half_extents.x, -global_limit_x, global_limit_x)
	if cell_min_x > cell_max_x:
		var mid_x: float = clampf(
			(cell_rect.position.x + pad_left + cell_rect.end.x - pad_right) * 0.5,
			-global_limit_x,
			global_limit_x
		)
		cell_min_x = mid_x
		cell_max_x = mid_x

	var cell_min_z: float = clampf(cell_rect.position.y + pad_top + half_extents.y, -global_limit_z, global_limit_z)
	var cell_max_z: float = clampf(cell_rect.end.y - pad_bottom - half_extents.y, -global_limit_z, global_limit_z)
	if cell_min_z > cell_max_z:
		var mid_z: float = clampf(
			(cell_rect.position.y + pad_top + cell_rect.end.y - pad_bottom) * 0.5,
			-global_limit_z,
			global_limit_z
		)
		cell_min_z = mid_z
		cell_max_z = mid_z

	var cell_attempts: int = int(MAX_STRUCTURE_ATTEMPTS * 0.65)
	for attempt: int in MAX_STRUCTURE_ATTEMPTS:
		var in_cell: bool = attempt < cell_attempts
		var candidate := Vector2(
			rng.randf_range(cell_min_x, cell_max_x) if in_cell else rng.randf_range(-global_limit_x, global_limit_x),
			rng.randf_range(cell_min_z, cell_max_z) if in_cell else rng.randf_range(-global_limit_z, global_limit_z)
		)
		var enforce_dist: bool = attempt < int(MAX_STRUCTURE_ATTEMPTS / 2) and structure_id >= 0
		if enforce_dist and not _is_far_from_structures(candidate, structure_centers, profile.min_structure_distance):
			continue
		if _can_place_footprint(candidate, half_extents, area_size, occupied, structure_id):
			return candidate
	return Vector2(NAN, NAN)


func _is_far_from_structures(candidate: Vector2, centers: Array[Vector2], min_distance: float) -> bool:
	if min_distance <= 0.0:
		return true
	var min_sq: float = min_distance * min_distance
	for existing: Vector2 in centers:
		if candidate.distance_squared_to(existing) < min_sq:
			return false
	return true


func _can_place_footprint(
	pos: Vector2,
	half_extents: Vector2,
	area_size: Vector3,
	occupied: Array[Footprint2D],
	ignore_structure_id: int
) -> bool:
	var half_area_x: float = area_size.x * 0.5
	var half_area_z: float = area_size.z * 0.5
	if occupied.is_empty() and pos.length_squared() < 0.0001 and (half_extents.x > half_area_x or half_extents.y > half_area_z):
		return true
	if absf(pos.x) + half_extents.x > half_area_x + 0.01:
		return false
	if absf(pos.y) + half_extents.y > half_area_z + 0.01:
		return false

	var min_gap: float = box_spacing
	for fp: Footprint2D in occupied:
		if ignore_structure_id >= 0 and fp.structure_id == ignore_structure_id:
			continue
		var dx: float = absf(pos.x - fp.position.x)
		var dz: float = absf(pos.y - fp.position.y)
		if dx < (half_extents.x + fp.half_extents.x + min_gap) and dz < (half_extents.y + fp.half_extents.y + min_gap):
			return false
	return true


func _sample_stack_scales(
	rng: RandomNumberGenerator,
	count: int,
	profile: VolumeProfile,
	raw_size: Vector3
) -> Array[Vector3]:
	var scales: Array[Vector3] = []
	for i: int in count:
		var sampled: Vector3 = _sample_single_scale(rng)
		if adapt_to_scale:
			var bx: float = maxf(raw_size.x * base_scale * sampled.x, MIN_VALID_DIMENSION)
			var bz: float = maxf(raw_size.z * base_scale * sampled.z, MIN_VALID_DIMENSION)
			var ratio_x: float = profile.max_footprint_size.x / bx
			var ratio_z: float = profile.max_footprint_size.y / bz
			var fit_ratio: float = minf(1.0, minf(ratio_x, ratio_z))
			if fit_ratio < 1.0:
				sampled *= maxf(fit_ratio, 0.25)
		scales.append(sampled)
	if taper_stacks and scales.size() > 1:
		scales.sort_custom(func(a: Vector3, b: Vector3) -> bool:
			return (a.x * a.z) > (b.x * b.z)
		)
	return scales


func _sample_single_scale(rng: RandomNumberGenerator) -> Vector3:
	var preset := Vector3.ONE
	if use_size_presets and not size_presets.is_empty():
		preset = size_presets[rng.randi_range(0, size_presets.size() - 1)]

	var min_x: float = minf(scale_min.x, scale_max.x)
	var max_x: float = maxf(scale_min.x, scale_max.x)
	if uniform_scale_variation:
		var factor: float = rng.randf_range(min_x, max_x)
		return preset * factor

	var min_y: float = minf(scale_min.y, scale_max.y)
	var max_y: float = maxf(scale_min.y, scale_max.y)
	var min_z: float = minf(scale_min.z, scale_max.z)
	var max_z: float = maxf(scale_min.z, scale_max.z)
	return preset * Vector3(
		rng.randf_range(min_x, max_x),
		rng.randf_range(min_y, max_y),
		rng.randf_range(min_z, max_z)
	)


func _sample_base_yaw(rng: RandomNumberGenerator) -> float:
	if snap_rotation_90:
		return float(rng.randi_range(0, 3)) * ROTATION_SNAP_STEP_RAD
	return rng.randf_range(0.0, TAU)


func _resolve_row_direction_2d(rng: RandomNumberGenerator, area_size: Vector3) -> Vector2:
	if adapt_to_scale:
		if area_size.x > area_size.z * 1.45:
			return Vector2.RIGHT if rng.randf() < 0.8 else Vector2.LEFT
		if area_size.z > area_size.x * 1.45:
			return Vector2.DOWN if rng.randf() < 0.8 else Vector2.UP
	if randomize_row_direction:
		var angle: float = _sample_base_yaw(rng)
		return Vector2(cos(angle), sin(angle))
	var raw := Vector2(row_direction.x, row_direction.z)
	if raw.length_squared() < 0.0001:
		return Vector2.RIGHT
	return raw.normalized()


func _rotated_xz_half_extents(box_size: Vector3, yaw: float) -> Vector2:
	var cos_a: float = absf(cos(yaw))
	var sin_a: float = absf(sin(yaw))
	var half_x: float = (box_size.x * cos_a + box_size.z * sin_a) * 0.5
	var half_z: float = (box_size.x * sin_a + box_size.z * cos_a) * 0.5
	return Vector2(half_x, half_z)


func _sample_color(rng: RandomNumberGenerator) -> Color:
	if not enable_color_variation or color_palette.is_empty():
		return Color.WHITE
	return color_palette[rng.randi_range(0, color_palette.size() - 1)]


func _sample_material_index(rng: RandomNumberGenerator) -> int:
	if material_variants.is_empty():
		return -1
	return rng.randi_range(0, material_variants.size() - 1)


func _sample_product_name(rng: RandomNumberGenerator) -> String:
	if product_names.is_empty():
		return ""
	return product_names[rng.randi_range(0, product_names.size() - 1)]


## Construye uno o más MultiMeshInstance3D agrupados por material para minimizar draw calls.
func _build_multimesh_batches(active_mesh: Mesh) -> void:
	if _placements.is_empty() or active_mesh == null:
		return

	var batches: Dictionary = {}
	for placement: BoxPlacement in _placements:
		var mat_idx: int = placement.material_index
		if not batches.has(mat_idx):
			batches[mat_idx] = []
		(batches[mat_idx] as Array).append(placement)

	var batch_keys: Array = batches.keys()
	for idx: int in batch_keys.size():
		var mat_key: int = batch_keys[idx]
		var group: Array = batches[mat_key]
		var instance := MultiMeshInstance3D.new()
		instance.name = "MultiMeshBoxes" if batch_keys.size() == 1 else "MultiMeshVariant%02d" % (idx + 1)
		instance.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if cast_shadows
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
		instance.visibility_range_end = 0.0 if Engine.is_editor_hint() else visibility_distance

		var chosen_mat: Material = _resolve_batch_material(active_mesh, mat_key)
		if chosen_mat != null:
			instance.material_override = chosen_mat

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = enable_color_variation
		mm.mesh = active_mesh
		mm.instance_count = group.size()

		for item_i: int in group.size():
			var item: BoxPlacement = group[item_i]
			mm.set_instance_transform(item_i, item.transform)
			if enable_color_variation:
				mm.set_instance_color(item_i, item.color)

		instance.multimesh = mm
		_generated_root.add_child(instance)


func _resolve_batch_material(active_mesh: Mesh, material_index: int) -> Material:
	var base_mat: Material = null
	if material_index >= 0 and material_index < material_variants.size():
		base_mat = material_variants[material_index]
	if base_mat == null:
		base_mat = material_override
	if base_mat == null and active_mesh != null and active_mesh.get_surface_count() > 0:
		base_mat = active_mesh.surface_get_material(0)

	if enable_color_variation and base_mat is BaseMaterial3D:
		var std_mat: BaseMaterial3D = (base_mat as BaseMaterial3D).duplicate() as BaseMaterial3D
		std_mat.vertex_color_use_as_albedo = true
		return std_mat
	return base_mat


## Genera un único StaticBody3D con CollisionShape3D combinadas por pila o caja.
func _build_static_collisions() -> void:
	if _collision_volumes.is_empty():
		return

	var static_body := StaticBody3D.new()
	static_body.name = "StaticCollision"
	_generated_root.add_child(static_body)

	for idx: int in _collision_volumes.size():
		var vol: CollisionVolume = _collision_volumes[idx]
		var shape := BoxShape3D.new()
		shape.size = vol.size

		var col_node := CollisionShape3D.new()
		col_node.name = "CollisionShape%03d" % (idx + 1)
		col_node.shape = shape
		col_node.transform = Transform3D(Basis(Vector3.UP, vol.yaw), vol.center)
		static_body.add_child(col_node)


## Instancia o reutiliza escenas desde el Object Pool cuando use_multimesh == false.
func _build_pooled_scene_instances(active_mesh: Mesh, metrics: Dictionary) -> void:
	var required: int = _placements.size()
	_ensure_pool_capacity(required, active_mesh)

	var scene_raw_size: Vector3 = metrics["scene_raw_size"]
	var scene_bottom_center: Vector3 = metrics["scene_bottom_center"]

	for idx: int in _node_pool.size():
		var node: Node3D = _node_pool[idx]
		if not is_instance_valid(node):
			continue
		if idx >= required:
			_set_pooled_node_active(node, false)
			continue

		var placement: BoxPlacement = _placements[idx]
		var scale_ratio := Vector3(
			placement.size.x / maxf(scene_raw_size.x, MIN_VALID_DIMENSION),
			placement.size.y / maxf(scene_raw_size.y, MIN_VALID_DIMENSION),
			placement.size.z / maxf(scene_raw_size.z, MIN_VALID_DIMENSION)
		)
		var inst_basis: Basis = Basis(Vector3.UP, placement.yaw) * Basis.from_scale(scale_ratio)
		var bottom_pos: Vector3 = placement.center - Vector3(0.0, placement.size.y * 0.5, 0.0)
		var inst_origin: Vector3 = bottom_pos - (inst_basis * scene_bottom_center)

		node.transform = Transform3D(inst_basis, inst_origin)
		_configure_pooled_instance(node, placement, active_mesh)
		_set_pooled_node_active(node, true)


func _ensure_pool_capacity(target_count: int, active_mesh: Mesh) -> void:
	var valid_pool: Array[Node3D] = []
	for existing: Node3D in _node_pool:
		if is_instance_valid(existing):
			valid_pool.append(existing)
	_node_pool = valid_pool

	while _node_pool.size() < target_count:
		var instance: Node3D = null
		if box_scene != null:
			instance = box_scene.instantiate() as Node3D
		if instance == null:
			var fallback_mi := MeshInstance3D.new()
			fallback_mi.mesh = active_mesh
			instance = fallback_mi
		instance.name = "BoxInstance%03d" % (_node_pool.size() + 1)
		_pool_root.add_child(instance)
		_node_pool.append(instance)


func _configure_pooled_instance(node: Node3D, placement: BoxPlacement, _active_mesh: Mesh) -> void:
	if "product_name" in node:
		node.set("product_name", placement.product_name)
	if node is RigidBody3D:
		var rb := node as RigidBody3D
		rb.linear_velocity = Vector3.ZERO
		rb.angular_velocity = Vector3.ZERO
		rb.freeze = freeze_rigidbodies

	var explicit_mat: Material = null
	if placement.material_index >= 0 and placement.material_index < material_variants.size():
		explicit_mat = material_variants[placement.material_index]
	elif box_scene == null:
		explicit_mat = material_override

	_apply_tint_to_hierarchy(node, explicit_mat, placement.color)


func _apply_tint_to_hierarchy(node: Node, explicit_mat: Material, tint: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var source_mat: Material = explicit_mat
		if source_mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			source_mat = mi.mesh.surface_get_material(0)
		if source_mat is BaseMaterial3D and enable_color_variation:
			var tinted: BaseMaterial3D = (source_mat as BaseMaterial3D).duplicate() as BaseMaterial3D
			tinted.albedo_color = tinted.albedo_color * tint
			mi.material_override = tinted
		elif explicit_mat != null:
			mi.material_override = explicit_mat
		else:
			mi.material_override = null
	for child: Node in node.get_children():
		_apply_tint_to_hierarchy(child, explicit_mat, tint)


func _set_pooled_node_active(node: Node3D, active: bool) -> void:
	node.visible = active
	node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if node is CollisionObject3D:
		for child: Node in node.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).disabled = not active


func _deactivate_all_pooled_nodes() -> void:
	for node: Node3D in _node_pool:
		if is_instance_valid(node):
			_set_pooled_node_active(node, false)


func _build_area_gizmo() -> void:
	var immediate := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = GIZMO_COLOR

	var eff_area: Vector3 = _effective_generation_area()
	var hx: float = eff_area.x * 0.5
	var hz: float = eff_area.z * 0.5
	var hy: float = eff_area.y

	var corners: Array[Vector3] = [
		Vector3(-hx, 0.0, -hz),
		Vector3(hx, 0.0, -hz),
		Vector3(hx, 0.0, hz),
		Vector3(-hx, 0.0, hz),
		Vector3(-hx, hy, -hz),
		Vector3(hx, hy, -hz),
		Vector3(hx, hy, hz),
		Vector3(-hx, hy, hz),
	]
	var edges: Array[int] = [
		0, 1, 1, 2, 2, 3, 3, 0,
		4, 5, 5, 6, 6, 7, 7, 4,
		0, 4, 1, 5, 2, 6, 3, 7,
	]

	immediate.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for i: int in range(0, edges.size(), 2):
		immediate.surface_add_vertex(corners[edges[i]])
		immediate.surface_add_vertex(corners[edges[i + 1]])
	immediate.surface_end()

	var gizmo_instance := MeshInstance3D.new()
	gizmo_instance.name = "AreaPreviewGizmo"
	gizmo_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gizmo_instance.mesh = immediate
	_generated_root.add_child(gizmo_instance)


func _effective_seed() -> int:
	if not auto_vary_by_position:
		return random_seed
	var pos_hash: int = (
		int(round(position.x * 10.0)) * SEED_PRIME_X
		^ int(round(position.y * 10.0)) * SEED_PRIME_Y
		^ int(round(position.z * 10.0)) * SEED_PRIME_Z
	)
	return random_seed + pos_hash
