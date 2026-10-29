class_name Buyer
extends CharacterBody3D

@export var speed: float = 2.0
@export var rotation_speed: float = 8.0
@export var wait_time_at_door: float = 2.5
@export var wait_time_at_start: float = 2.0
@export var arrival_threshold: float = 0.25
@export var target_door: Node3D
@export var sidewalk_x: float = -16.60
@export var custom_waypoints: Array[Vector3] = []

var waypoints: Array[Vector3] = []
var current_waypoint_index: int = 0
var door_waypoint_index: int = 1
var start_waypoint_index: int = 3
var is_waiting: bool = false
var wait_timer: float = 0.0


func _ready() -> void:
	_setup_waypoints()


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
		if wait_timer <= 0.0:
			is_waiting = false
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
		wait_timer = wait_time_at_door
	elif index == start_waypoint_index:
		is_waiting = true
		wait_timer = wait_time_at_start
	else:
		_advance_waypoint()


func _advance_waypoint() -> void:
	current_waypoint_index = (current_waypoint_index + 1) % waypoints.size()
