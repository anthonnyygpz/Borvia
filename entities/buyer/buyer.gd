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
var _eyes_node: Node3D = null

@onready var interactable: Interactable = get_node_or_null("Interactable")
@onready var mesh_instance: MeshInstance3D = get_node_or_null("MeshInstance3D")


func _ready() -> void:
	randomize()
	add_to_group("buyer")
	_setup_waypoints()
	_randomize_buyer_appearance()
	if interactable:
		interactable.interaction_executed.connect(_on_interact)
	if target_door and target_door.has_signal("window_opened"):
		target_door.connect("window_opened", _on_window_opened)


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

	if waypoints.is_empty():
		move_and_slide()
		return

	if is_waiting:
		wait_timer -= delta
		if current_waypoint_index == door_waypoint_index:
			_rotate_towards(Vector3(1.0, 0.0, 0.0), delta)
		if wait_timer <= 0.0 and not is_waiting_order and not is_at_door:
			is_waiting = false
			visible = true
			_randomize_buyer_appearance()
			_advance_waypoint()
		velocity.x = move_toward(velocity.x, 0.0, speed * 2.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 2.0 * delta)
		move_and_slide()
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
	var was_anomalous: bool = is_anomalous
	is_waiting_order = false
	is_at_door = false
	has_requested_order = false
	is_waiting = false
	set_anomalous(false)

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
	if not mesh_instance:
		mesh_instance = get_node_or_null("MeshInstance3D") as MeshInstance3D
	if not mesh_instance:
		return

	if enabled:
		var dark_mat: StandardMaterial3D = StandardMaterial3D.new()
		dark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark_mat.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
		mesh_instance.material_override = dark_mat
		_ensure_anomalous_eyes(true)
	else:
		_ensure_anomalous_eyes(false)
		_randomize_buyer_appearance()


func dismiss_anomalous_buyer() -> void:
	if not is_at_door:
		return
	is_waiting_order = false
	is_at_door = false
	has_requested_order = false
	is_waiting = false
	set_anomalous(false)
	if OrderManager.instance:
		OrderManager.instance.clear_order()
	_advance_waypoint()


func _ensure_anomalous_eyes(show_eyes: bool) -> void:
	if not _eyes_node and show_eyes:
		_eyes_node = Node3D.new()
		_eyes_node.name = "AnomalousEyes"
		add_child(_eyes_node)
		var eye_mat: StandardMaterial3D = StandardMaterial3D.new()
		eye_mat.albedo_color = Color(1.0, 0.05, 0.05, 1.0)
		eye_mat.emission_enabled = true
		eye_mat.emission = Color(1.0, 0.05, 0.05, 1.0)
		eye_mat.emission_energy_multiplier = 3.5
		var eye_mesh: SphereMesh = SphereMesh.new()
		eye_mesh.radius = 0.03
		eye_mesh.height = 0.06
		for side: float in [-0.08, 0.08]:
			var eye: MeshInstance3D = MeshInstance3D.new()
			eye.mesh = eye_mesh
			eye.material_override = eye_mat
			eye.position = Vector3(side, 1.55, -0.26)
			_eyes_node.add_child(eye)
	if _eyes_node:
		_eyes_node.visible = show_eyes


func _randomize_buyer_appearance() -> void:
	if is_anomalous:
		return
	if not mesh_instance:
		mesh_instance = get_node_or_null("MeshInstance3D") as MeshInstance3D
	if not mesh_instance:
		return

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = BUYER_COLORS.pick_random()
	mesh_instance.material_override = mat
