class_name Buyer
extends CharacterBody3D

signal order_requested(order: Dictionary[String, int])
signal order_completed
signal anomalous_order_delivered

const BUYER_COLORS: Array[Color] = [
	Color(0.2, 0.45, 0.85),
	Color(0.85, 0.25, 0.2),
	Color(0.2, 0.75, 0.35),
	Color(0.95, 0.6, 0.15),
	Color(0.65, 0.25, 0.75),
	Color(0.15, 0.75, 0.75),
	Color(0.9, 0.85, 0.2),
	Color(0.35, 0.35, 0.4),
]

const SKIN_COLORS: Array[Color] = [
	Color(0.92, 0.76, 0.63),
	Color(0.85, 0.66, 0.52),
	Color(0.74, 0.54, 0.40),
	Color(0.58, 0.40, 0.28),
	Color(0.42, 0.28, 0.20),
]

const PANTS_COLORS: Array[Color] = [
	Color(0.15, 0.22, 0.36),
	Color(0.14, 0.15, 0.18),
	Color(0.28, 0.26, 0.22),
	Color(0.22, 0.28, 0.22),
	Color(0.45, 0.38, 0.28),
]

const HAIR_COLORS: Array[Color] = [
	Color(0.10, 0.08, 0.07),
	Color(0.22, 0.14, 0.09),
	Color(0.38, 0.22, 0.12),
	Color(0.65, 0.50, 0.25),
	Color(0.32, 0.32, 0.35),
]

const SHIRT_PATHS: Array[String] = [
	"HumanoidRoot/MeshInstance3D",
	"HumanoidRoot/ArmLeftPivot/UpperArmLeft",
	"HumanoidRoot/ArmRightPivot/UpperArmRight",
]
const SKIN_PATHS: Array[String] = [
	"HumanoidRoot/HeadPivot/NeckMesh",
	"HumanoidRoot/HeadPivot/HeadMesh",
	"HumanoidRoot/HeadPivot/NoseMesh",
	"HumanoidRoot/ArmLeftPivot/ForearmLeft",
	"HumanoidRoot/ArmLeftPivot/HandLeft",
	"HumanoidRoot/ArmRightPivot/ForearmRight",
	"HumanoidRoot/ArmRightPivot/HandRight",
]
const PANTS_PATHS: Array[String] = [
	"HumanoidRoot/PelvisMesh",
	"HumanoidRoot/LegLeftPivot/LegLeftMesh",
	"HumanoidRoot/LegRightPivot/LegRightMesh",
]
const HAIR_PATHS: Array[String] = [
	"HumanoidRoot/HeadPivot/HairTopMesh",
	"HumanoidRoot/HeadPivot/HairBackMesh",
]
const SHOE_PATHS: Array[String] = [
	"HumanoidRoot/LegLeftPivot/ShoeLeftMesh",
	"HumanoidRoot/LegRightPivot/ShoeRightMesh",
]
const EYE_PATHS: Array[String] = [
	"HumanoidRoot/HeadPivot/EyeLeft",
	"HumanoidRoot/HeadPivot/EyeRight",
]

@export var catalog: OrderCatalog
@export var speed: float = 2.0
@export var rotation_speed: float = 8.0
@export var wait_time_at_door: float = 2.5
@export var wait_time_at_start: float = 2.0
@export var min_wait_time_at_start: float = 0.5
@export var max_wait_time_at_start: float = 30.0
@export var arrival_threshold: float = 0.25
@export var target_door: Node3D
@export var sidewalk_x: float = -16.60
@export var custom_waypoints: Array[Vector3] = []

var waypoints: Array[Vector3] = []
var current_waypoint_index: int = 0
var door_waypoint_index: int = 1
var start_waypoint_index: int = 3
var is_waiting: bool = false
var is_waiting_order: bool = false
var is_at_door: bool = false
var has_requested_order: bool = false
var wait_timer: float = 0.0
var is_anomalous: bool = false
var is_store_open: bool = true
var _walk_cycle: float = 0.0
var _idle_cycle: float = 0.0

var _shirt_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _pants_mat: StandardMaterial3D
var _hair_mat: StandardMaterial3D
var _shoe_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _anomalous_body_mat: StandardMaterial3D
var _anomalous_eye_mat: StandardMaterial3D

@onready var interactable: Interactable = get_node_or_null("Interactable")
@onready var humanoid_root: Node3D = get_node_or_null("HumanoidRoot")
@onready var mesh_instance: MeshInstance3D = get_node_or_null("HumanoidRoot/MeshInstance3D")
@onready var head_pivot: Node3D = get_node_or_null("HumanoidRoot/HeadPivot")
@onready var arm_left_pivot: Node3D = get_node_or_null("HumanoidRoot/ArmLeftPivot")
@onready var arm_right_pivot: Node3D = get_node_or_null("HumanoidRoot/ArmRightPivot")
@onready var leg_left_pivot: Node3D = get_node_or_null("HumanoidRoot/LegLeftPivot")
@onready var leg_right_pivot: Node3D = get_node_or_null("HumanoidRoot/LegRightPivot")


func _ready() -> void:
	randomize()
	add_to_group("buyer")
	_init_materials()
	_setup_waypoints()
	_randomize_buyer_appearance()
	if interactable:
		interactable.interaction_executed.connect(_on_interact)
	if target_door and target_door.has_signal("window_opened"):
		target_door.connect("window_opened", _on_window_opened)
	call_deferred("_bind_open_sign")


func _bind_open_sign() -> void:
	var sign_node: OpenSign = get_tree().get_first_node_in_group("open_sign") as OpenSign
	if not sign_node:
		return
	if not sign_node.store_opened.is_connected(_on_store_opened):
		sign_node.store_opened.connect(_on_store_opened)
	if not sign_node.is_open:
		is_store_open = false
		visible = false
		current_waypoint_index = 0
		if not waypoints.is_empty():
			global_position = waypoints[start_waypoint_index]


func _on_store_opened() -> void:
	is_store_open = true
	is_waiting = false
	visible = true
	current_waypoint_index = 0


func _init_materials() -> void:
	_shirt_mat = _extract_or_create_material("HumanoidRoot/MeshInstance3D", 0.85)
	_skin_mat = _extract_or_create_material("HumanoidRoot/HeadPivot/HeadMesh", 0.75)
	_pants_mat = _extract_or_create_material("HumanoidRoot/PelvisMesh", 0.88)
	_hair_mat = _extract_or_create_material("HumanoidRoot/HeadPivot/HairTopMesh", 0.90)
	_shoe_mat = _extract_or_create_material("HumanoidRoot/LegLeftPivot/ShoeLeftMesh", 0.70)
	_eye_mat = _extract_or_create_material("HumanoidRoot/HeadPivot/EyeLeft", 0.30)

	_anomalous_body_mat = StandardMaterial3D.new()
	_anomalous_body_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_anomalous_body_mat.albedo_color = Color(0.0, 0.0, 0.0, 1.0)

	_anomalous_eye_mat = StandardMaterial3D.new()
	_anomalous_eye_mat.albedo_color = Color(1.0, 0.05, 0.05, 1.0)
	_anomalous_eye_mat.emission_enabled = true
	_anomalous_eye_mat.emission = Color(1.0, 0.05, 0.05, 1.0)
	_anomalous_eye_mat.emission_energy_multiplier = 3.8


func _extract_or_create_material(node_path: String, roughness_val: float) -> StandardMaterial3D:
	var m: MeshInstance3D = get_node_or_null(node_path) as MeshInstance3D
	if m and m.material_override is StandardMaterial3D:
		return (m.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.roughness = roughness_val
	return mat


func _process(_delta: float) -> void:
	if is_at_door and not has_requested_order and _is_window_open():
		_request_order()

	if interactable:
		if can_deliver():
			interactable.prompt_message = "Entregar pedido"
		else:
			interactable.prompt_message = ""


func _on_window_opened() -> void:
	if is_at_door and not has_requested_order:
		_request_order()


func _is_window_open() -> bool:
	if target_door and "is_open" in target_door:
		return target_door.is_open
	return target_door == null


func can_deliver() -> bool:
	if not is_waiting_order:
		return false
	if not OrderManager.instance or not OrderManager.instance.is_all_collected():
		return false
	if target_door and "is_open" in target_door:
		return target_door.is_open
	return true


func _on_interact(_player: Node3D) -> void:
	if can_deliver():
		complete_order()


func _setup_waypoints() -> void:
	if not custom_waypoints.is_empty():
		waypoints = custom_waypoints.duplicate()
		door_waypoint_index = 1 if waypoints.size() > 1 else 0
		start_waypoint_index = waypoints.size() - 1
		return

	var start_pos: Vector3 = global_position
	var door_z: float = target_door.global_position.z if target_door else 8.48
	var walk_x: float = sidewalk_x
	var corner_z: float = maxf(start_pos.z, 19.00)

	var corner_pos: Vector3 = Vector3(walk_x, start_pos.y, corner_z)
	var door_waypoint: Vector3 = Vector3(walk_x, start_pos.y, door_z)

	waypoints = [
		corner_pos,
		door_waypoint,
		corner_pos,
		start_pos
	]
	door_waypoint_index = 1
	start_waypoint_index = 3


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0

	if waypoints.is_empty() or not is_store_open:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_update_humanoid_animation(delta)
		return

	if is_waiting:
		wait_timer -= delta
		if current_waypoint_index == door_waypoint_index:
			_rotate_towards(Vector3(1.0, 0.0, 0.0), delta)
		if wait_timer <= 0.0 and current_waypoint_index == start_waypoint_index:
			is_waiting = false
			is_anomalous = false
			_randomize_buyer_appearance()
			visible = true
			_advance_waypoint()
		velocity.x = move_toward(velocity.x, 0.0, speed * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 2.0 * delta)
		move_and_slide()
		_update_humanoid_animation(delta)
		return

	var target: Vector3 = waypoints[current_waypoint_index]
	var diff: Vector3 = target - global_position
	var horizontal_diff: Vector3 = Vector3(diff.x, 0.0, diff.z)

	if horizontal_diff.length() <= arrival_threshold:
		_on_waypoint_reached(current_waypoint_index)
	else:
		var move_dir: Vector3 = horizontal_diff.normalized()
		velocity.x = move_dir.x * speed
		velocity.z = move_dir.z * speed
		_rotate_towards(move_dir, delta)

	move_and_slide()
	_update_humanoid_animation(delta)


func _update_humanoid_animation(delta: float) -> void:
	if not humanoid_root:
		return

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.15 and not is_waiting:
		_walk_cycle += delta * horiz_speed * 3.6
		var swing: float = sin(_walk_cycle) * 0.55
		var bob: float = absf(sin(_walk_cycle)) * 0.032

		humanoid_root.position.y = lerpf(humanoid_root.position.y, bob, delta * 12.0)
		if arm_left_pivot:
			arm_left_pivot.rotation.x = lerpf(arm_left_pivot.rotation.x, swing, delta * 14.0)
		if arm_right_pivot:
			arm_right_pivot.rotation.x = lerpf(arm_right_pivot.rotation.x, -swing, delta * 14.0)
		if leg_left_pivot:
			leg_left_pivot.rotation.x = lerpf(leg_left_pivot.rotation.x, -swing * 0.85, delta * 14.0)
		if leg_right_pivot:
			leg_right_pivot.rotation.x = lerpf(leg_right_pivot.rotation.x, swing * 0.85, delta * 14.0)
		if head_pivot:
			head_pivot.rotation.x = lerpf(head_pivot.rotation.x, 0.0, delta * 8.0)
	else:
		_idle_cycle += delta * 2.2
		var breath: float = sin(_idle_cycle) * 0.012
		humanoid_root.position.y = lerpf(humanoid_root.position.y, breath, delta * 6.0)
		if arm_left_pivot:
			arm_left_pivot.rotation.x = lerpf(arm_left_pivot.rotation.x, 0.0, delta * 8.0)
		if arm_right_pivot:
			arm_right_pivot.rotation.x = lerpf(arm_right_pivot.rotation.x, 0.0, delta * 8.0)
		if leg_left_pivot:
			leg_left_pivot.rotation.x = lerpf(leg_left_pivot.rotation.x, 0.0, delta * 8.0)
		if leg_right_pivot:
			leg_right_pivot.rotation.x = lerpf(leg_right_pivot.rotation.x, 0.0, delta * 8.0)
		if head_pivot:
			head_pivot.rotation.x = lerpf(head_pivot.rotation.x, sin(_idle_cycle * 0.7) * 0.03, delta * 6.0)


func _rotate_towards(move_dir: Vector3, delta: float) -> void:
	if move_dir.length_squared() < 0.001:
		return
	var target_quat: Quaternion = Basis.looking_at(move_dir, Vector3.UP).get_rotation_quaternion()
	var current_quat: Quaternion = transform.basis.get_rotation_quaternion()
	transform.basis = Basis(current_quat.slerp(target_quat, rotation_speed * delta))


func _on_waypoint_reached(index: int) -> void:
	if index == door_waypoint_index:
		is_waiting = true
		is_at_door = true
		has_requested_order = false
		wait_timer = wait_time_at_door
		if _is_window_open():
			_request_order()
	elif index == start_waypoint_index:
		is_waiting = true
		wait_timer = randf_range(min_wait_time_at_start, max_wait_time_at_start)
		visible = false
	else:
		_advance_waypoint()


func _advance_waypoint() -> void:
	current_waypoint_index = (current_waypoint_index + 1) % waypoints.size()


func _request_order() -> void:
	if not catalog or has_requested_order:
		return
	has_requested_order = true
	is_waiting_order = true
	order_requested.emit(catalog.generate_order())


func complete_order() -> void:
	if not is_waiting_order:
		return
	is_store_open = true
	var was_anomalous: bool = is_anomalous
	is_waiting_order = false
	is_at_door = false
	has_requested_order = false
	is_waiting = false
	is_anomalous = false

	if OrderManager.instance:
		OrderManager.instance.clear_order()

	if target_door and target_door.has_method("close_window"):
		target_door.close_window()

	if was_anomalous:
		anomalous_order_delivered.emit()
	order_completed.emit()
	_advance_waypoint()


func set_anomalous(enabled: bool) -> void:
	is_anomalous = enabled
	if enabled:
		is_store_open = true
		visible = true
		_apply_material_to_paths(SHIRT_PATHS + SKIN_PATHS + PANTS_PATHS + HAIR_PATHS + SHOE_PATHS, _anomalous_body_mat)
		_apply_material_to_paths(EYE_PATHS, _anomalous_eye_mat)
	else:
		_randomize_buyer_appearance()


func dismiss_anomalous_buyer() -> void:
	if not is_at_door:
		return
	is_waiting_order = false
	is_at_door = false
	has_requested_order = false
	is_waiting = false
	is_anomalous = false
	if OrderManager.instance:
		OrderManager.instance.clear_order()
	_advance_waypoint()


func _randomize_buyer_appearance() -> void:
	if is_anomalous:
		return

	_shirt_mat.albedo_color = BUYER_COLORS.pick_random()
	_skin_mat.albedo_color = SKIN_COLORS.pick_random()
	_pants_mat.albedo_color = PANTS_COLORS.pick_random()
	_hair_mat.albedo_color = HAIR_COLORS.pick_random()
	_shoe_mat.albedo_color = Color(0.12, 0.12, 0.14)
	_eye_mat.albedo_color = Color(0.08, 0.08, 0.1)

	_apply_material_to_paths(SHIRT_PATHS, _shirt_mat)
	_apply_material_to_paths(SKIN_PATHS, _skin_mat)
	_apply_material_to_paths(PANTS_PATHS, _pants_mat)
	_apply_material_to_paths(HAIR_PATHS, _hair_mat)
	_apply_material_to_paths(SHOE_PATHS, _shoe_mat)
	_apply_material_to_paths(EYE_PATHS, _eye_mat)


func _apply_material_to_paths(paths: Array[String], mat: StandardMaterial3D) -> void:
	for p: String in paths:
		var m: MeshInstance3D = get_node_or_null(p) as MeshInstance3D
		if m:
			m.material_override = mat
