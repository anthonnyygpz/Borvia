class_name Buyer
extends CharacterBody3D

signal order_requested(order: Dictionary[String, int])
signal order_completed
signal anomalous_order_delivered

const BUYER_COLORS: Array[Color] = [
	Color(0.14, 0.20, 0.30),
	Color(0.38, 0.14, 0.14),
	Color(0.16, 0.26, 0.18),
	Color(0.36, 0.27, 0.16),
	Color(0.24, 0.18, 0.28),
	Color(0.20, 0.22, 0.24),
	Color(0.32, 0.30, 0.24),
	Color(0.12, 0.13, 0.15),
]

const INNER_SHIRT_COLORS: Array[Color] = [
	Color(0.76, 0.74, 0.70),
	Color(0.24, 0.25, 0.27),
	Color(0.58, 0.56, 0.52),
	Color(0.68, 0.62, 0.56),
]

const SKIN_COLORS: Array[Color] = [
	Color(0.89, 0.73, 0.60),
	Color(0.82, 0.63, 0.50),
	Color(0.71, 0.52, 0.39),
	Color(0.56, 0.38, 0.27),
	Color(0.41, 0.27, 0.19),
]

const PANTS_COLORS: Array[Color] = [
	Color(0.14, 0.18, 0.28),
	Color(0.12, 0.13, 0.15),
	Color(0.25, 0.23, 0.19),
	Color(0.18, 0.22, 0.18),
	Color(0.34, 0.29, 0.22),
]

const HAIR_COLORS: Array[Color] = [
	Color(0.09, 0.07, 0.06),
	Color(0.20, 0.13, 0.08),
	Color(0.34, 0.20, 0.11),
	Color(0.54, 0.42, 0.24),
	Color(0.30, 0.30, 0.32),
]

const SHIRT_PATHS: Array[String] = [
	"HumanoidRoot/TorsoPivot/WaistMesh",
	"HumanoidRoot/TorsoPivot/MeshInstance3D",
	"HumanoidRoot/TorsoPivot/ShouldersMesh",
	"HumanoidRoot/TorsoPivot/CollarMesh",
	"HumanoidRoot/TorsoPivot/LapelLeft",
	"HumanoidRoot/TorsoPivot/LapelRight",
	"HumanoidRoot/TorsoPivot/ArmLeftPivot/ShoulderLeft",
	"HumanoidRoot/TorsoPivot/ArmLeftPivot/UpperArmLeft",
	"HumanoidRoot/TorsoPivot/ArmLeftPivot/ElbowLeftPivot/ForearmLeft",
	"HumanoidRoot/TorsoPivot/ArmRightPivot/ShoulderRight",
	"HumanoidRoot/TorsoPivot/ArmRightPivot/UpperArmRight",
	"HumanoidRoot/TorsoPivot/ArmRightPivot/ElbowRightPivot/ForearmRight",
]
const INNER_SHIRT_PATHS: Array[String] = [
	"HumanoidRoot/TorsoPivot/InnerShirtMesh",
]
const SKIN_PATHS: Array[String] = [
	"HumanoidRoot/TorsoPivot/HeadPivot/NeckMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/HeadMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/JawMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/EarLeft",
	"HumanoidRoot/TorsoPivot/HeadPivot/EarRight",
	"HumanoidRoot/TorsoPivot/HeadPivot/NoseMesh",
	"HumanoidRoot/TorsoPivot/ArmLeftPivot/ElbowLeftPivot/HandLeft",
	"HumanoidRoot/TorsoPivot/ArmRightPivot/ElbowRightPivot/HandRight",
]
const PANTS_PATHS: Array[String] = [
	"HumanoidRoot/PelvisMesh",
	"HumanoidRoot/LegLeftPivot/ThighLeft",
	"HumanoidRoot/LegLeftPivot/KneeLeftPivot/LegLeftMesh",
	"HumanoidRoot/LegRightPivot/ThighRight",
	"HumanoidRoot/LegRightPivot/KneeRightPivot/LegRightMesh",
]
const HAIR_PATHS: Array[String] = [
	"HumanoidRoot/TorsoPivot/HeadPivot/HairTopMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/HairBackMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/HairFringeMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/BrowLeft",
	"HumanoidRoot/TorsoPivot/HeadPivot/BrowRight",
]
const SHOE_PATHS: Array[String] = [
	"HumanoidRoot/LegLeftPivot/KneeLeftPivot/ShoeLeftMesh",
	"HumanoidRoot/LegLeftPivot/KneeLeftPivot/ShoeLeftMesh/ShoeLeftToe",
	"HumanoidRoot/LegRightPivot/KneeRightPivot/ShoeRightMesh",
	"HumanoidRoot/LegRightPivot/KneeRightPivot/ShoeRightMesh/ShoeRightToe",
]
const ACCESSORY_PATHS: Array[String] = [
	"HumanoidRoot/BeltMesh",
	"HumanoidRoot/BeltBuckle",
	"HumanoidRoot/TorsoPivot/HeadPivot/MouthMesh",
	"HumanoidRoot/TorsoPivot/HeadPivot/ScleraLeft",
	"HumanoidRoot/TorsoPivot/HeadPivot/ScleraRight",
	"HumanoidRoot/LegLeftPivot/KneeLeftPivot/ShoeLeftMesh/ShoeLeftSole",
	"HumanoidRoot/LegRightPivot/KneeRightPivot/ShoeRightMesh/ShoeRightSole",
]
const EYE_PATHS: Array[String] = [
	"HumanoidRoot/TorsoPivot/HeadPivot/EyeLeft",
	"HumanoidRoot/TorsoPivot/HeadPivot/EyeRight",
]

@export var catalog: OrderCatalog
@export var variation_scenes: Array[PackedScene] = []
@export var speed: float = 2.0
@export var rotation_speed: float = 8.0
@export var wait_time_at_door: float = 2.5
@export var wait_time_at_start: float = 2.0
@export var min_wait_time_at_start: float = 0.8
@export var quick_arrival_max: float = 4.0
@export var normal_arrival_max: float = 26.0
@export var max_wait_time_at_start: float = 75.0
@export var randomize_initial_arrival: bool = true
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
var _inner_shirt_mat: StandardMaterial3D
var _skin_mat: StandardMaterial3D
var _pants_mat: StandardMaterial3D
var _hair_mat: StandardMaterial3D
var _shoe_mat: StandardMaterial3D
var _sclera_mat: StandardMaterial3D
var _eye_mat: StandardMaterial3D
var _accessory_default_mats: Dictionary[String, Material] = {}
var _anomalous_body_mat: StandardMaterial3D
var _anomalous_eye_mat: StandardMaterial3D
var _active_variation: BuyerVariation = null
var _active_head_attach: Node3D = null
var _active_torso_attach: Node3D = null
var _last_variation_index: int = -1

@onready var interactable: Interactable = get_node_or_null("Interactable")
@onready var audio_anomalous_whisper: AudioStreamPlayer3D = get_node_or_null("AudioAnomalousWhisper")
@onready var humanoid_root: Node3D = get_node_or_null("HumanoidRoot")
@onready var torso_pivot: Node3D = get_node_or_null("HumanoidRoot/TorsoPivot")
@onready var mesh_instance: MeshInstance3D = get_node_or_null("HumanoidRoot/TorsoPivot/MeshInstance3D")
@onready var head_pivot: Node3D = get_node_or_null("HumanoidRoot/TorsoPivot/HeadPivot")
@onready var arm_left_pivot: Node3D = get_node_or_null("HumanoidRoot/TorsoPivot/ArmLeftPivot")
@onready var arm_right_pivot: Node3D = get_node_or_null("HumanoidRoot/TorsoPivot/ArmRightPivot")
@onready var elbow_left_pivot: Node3D = get_node_or_null("HumanoidRoot/TorsoPivot/ArmLeftPivot/ElbowLeftPivot")
@onready var elbow_right_pivot: Node3D = get_node_or_null("HumanoidRoot/TorsoPivot/ArmRightPivot/ElbowRightPivot")
@onready var leg_left_pivot: Node3D = get_node_or_null("HumanoidRoot/LegLeftPivot")
@onready var leg_right_pivot: Node3D = get_node_or_null("HumanoidRoot/LegRightPivot")
@onready var knee_left_pivot: Node3D = get_node_or_null("HumanoidRoot/LegLeftPivot/KneeLeftPivot")
@onready var knee_right_pivot: Node3D = get_node_or_null("HumanoidRoot/LegRightPivot/KneeRightPivot")


func _ready() -> void:
	randomize()
	add_to_group("buyer")
	_init_materials()
	_setup_waypoints()
	_randomize_buyer_appearance()
	if interactable:
		interactable.interaction_executed.connect(_on_interact)
	if audio_anomalous_whisper:
		audio_anomalous_whisper.finished.connect(_on_anomalous_whisper_finished)
	if target_door and target_door.has_signal("window_opened"):
		target_door.connect("window_opened", _on_window_opened)
	if randomize_initial_arrival and not waypoints.is_empty():
		is_waiting = true
		current_waypoint_index = start_waypoint_index
		wait_timer = randf_range(2.0, 14.0)
		visible = false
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
	if not waypoints.is_empty():
		is_waiting = true
		current_waypoint_index = start_waypoint_index
		wait_timer = randf_range(2.0, 8.0)
		visible = false
	else:
		is_waiting = false
		visible = true
		current_waypoint_index = 0


func _init_materials() -> void:
	_shirt_mat = _extract_or_create_material("HumanoidRoot/TorsoPivot/MeshInstance3D", 0.88)
	_inner_shirt_mat = _extract_or_create_material("HumanoidRoot/TorsoPivot/InnerShirtMesh", 0.90)
	_skin_mat = _extract_or_create_material("HumanoidRoot/TorsoPivot/HeadPivot/HeadMesh", 0.68)
	_pants_mat = _extract_or_create_material("HumanoidRoot/PelvisMesh", 0.90)
	_hair_mat = _extract_or_create_material("HumanoidRoot/TorsoPivot/HeadPivot/HairTopMesh", 0.82)
	_shoe_mat = _extract_or_create_material("HumanoidRoot/LegLeftPivot/KneeLeftPivot/ShoeLeftMesh", 0.68)
	_sclera_mat = _extract_or_create_material("HumanoidRoot/TorsoPivot/HeadPivot/ScleraLeft", 0.22)
	_eye_mat = _extract_or_create_material("HumanoidRoot/TorsoPivot/HeadPivot/EyeLeft", 0.12)
	for path: String in ACCESSORY_PATHS:
		var m: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
		if m and m.material_override:
			_accessory_default_mats[path] = m.material_override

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
	if not OrderManager.instance:
		return false
	if not OrderManager.instance.is_all_scanned() or not OrderManager.instance.is_paid:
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
			var face_dir: Vector3 = Vector3(1.0, 0.0, 0.0)
			if target_door:
				var to_door: Vector3 = target_door.global_position - global_position
				to_door.y = 0.0
				if to_door.length_squared() > 0.001:
					face_dir = to_door.normalized()
			_rotate_towards(face_dir, delta)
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
	var smooth: float = 1.0 - exp(-12.0 * delta)
	if horiz_speed > 0.15 and not is_waiting:
		_walk_cycle += delta * horiz_speed * 3.5
		var phase: float = _walk_cycle
		var leg_swing: float = sin(phase) * 0.48
		var arm_swing: float = sin(phase) * 0.42
		var bob: float = absf(sin(phase)) * 0.028
		var left_knee: float = maxf(0.0, sin(phase - 0.5)) * 0.62
		var right_knee: float = maxf(0.0, -sin(phase - 0.5)) * 0.62
		var left_elbow: float = 0.22 + maxf(0.0, arm_swing) * 0.45
		var right_elbow: float = 0.22 + maxf(0.0, -arm_swing) * 0.45

		humanoid_root.position.y = lerpf(humanoid_root.position.y, bob, smooth)
		if torso_pivot:
			torso_pivot.rotation.y = lerpf(torso_pivot.rotation.y, -sin(phase) * 0.08, smooth)
			torso_pivot.rotation.x = lerpf(torso_pivot.rotation.x, 0.04, smooth)
		if arm_left_pivot:
			arm_left_pivot.rotation.x = lerpf(arm_left_pivot.rotation.x, arm_swing, smooth)
		if arm_right_pivot:
			arm_right_pivot.rotation.x = lerpf(arm_right_pivot.rotation.x, -arm_swing, smooth)
		if elbow_left_pivot:
			elbow_left_pivot.rotation.x = lerpf(elbow_left_pivot.rotation.x, left_elbow, smooth)
		if elbow_right_pivot:
			elbow_right_pivot.rotation.x = lerpf(elbow_right_pivot.rotation.x, right_elbow, smooth)
		if leg_left_pivot:
			leg_left_pivot.rotation.x = lerpf(leg_left_pivot.rotation.x, -leg_swing, smooth)
		if leg_right_pivot:
			leg_right_pivot.rotation.x = lerpf(leg_right_pivot.rotation.x, leg_swing, smooth)
		if knee_left_pivot:
			knee_left_pivot.rotation.x = lerpf(knee_left_pivot.rotation.x, -left_knee, smooth)
		if knee_right_pivot:
			knee_right_pivot.rotation.x = lerpf(knee_right_pivot.rotation.x, -right_knee, smooth)
		if head_pivot:
			head_pivot.rotation.x = lerpf(head_pivot.rotation.x, -0.02, smooth)
			head_pivot.rotation.y = lerpf(head_pivot.rotation.y, sin(phase) * 0.04, smooth)
	else:
		_idle_cycle += delta * 1.9
		var breath: float = sin(_idle_cycle) * 0.008
		var idle_smooth: float = 1.0 - exp(-7.0 * delta)
		humanoid_root.position.y = lerpf(humanoid_root.position.y, breath, idle_smooth)
		if torso_pivot:
			torso_pivot.rotation.y = lerpf(torso_pivot.rotation.y, sin(_idle_cycle * 0.45) * 0.025, idle_smooth)
			torso_pivot.rotation.x = lerpf(torso_pivot.rotation.x, breath * 1.2, idle_smooth)
		if arm_left_pivot:
			arm_left_pivot.rotation.x = lerpf(arm_left_pivot.rotation.x, 0.02, idle_smooth)
		if arm_right_pivot:
			arm_right_pivot.rotation.x = lerpf(arm_right_pivot.rotation.x, 0.02, idle_smooth)
		if elbow_left_pivot:
			elbow_left_pivot.rotation.x = lerpf(elbow_left_pivot.rotation.x, 0.24, idle_smooth)
		if elbow_right_pivot:
			elbow_right_pivot.rotation.x = lerpf(elbow_right_pivot.rotation.x, 0.24, idle_smooth)
		if leg_left_pivot:
			leg_left_pivot.rotation.x = lerpf(leg_left_pivot.rotation.x, 0.0, idle_smooth)
		if leg_right_pivot:
			leg_right_pivot.rotation.x = lerpf(leg_right_pivot.rotation.x, 0.0, idle_smooth)
		if knee_left_pivot:
			knee_left_pivot.rotation.x = lerpf(knee_left_pivot.rotation.x, 0.0, idle_smooth)
		if knee_right_pivot:
			knee_right_pivot.rotation.x = lerpf(knee_right_pivot.rotation.x, 0.0, idle_smooth)
		_update_idle_head_look(idle_smooth)


func _update_idle_head_look(idle_smooth: float) -> void:
	if not head_pivot:
		return
	var target_yaw: float = sin(_idle_cycle * 0.55) * 0.06
	var target_pitch: float = sin(_idle_cycle * 0.7) * 0.025
	if is_at_door:
		var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if player:
			var local_target: Vector3 = to_local(player.global_position + Vector3(0.0, 1.45, 0.0))
			if local_target.z < -0.1:
				target_yaw = clampf(atan2(-local_target.x, -local_target.z), -0.6, 0.6)
				var horiz_dist: float = maxf(Vector2(local_target.x, local_target.z).length(), 0.5)
				target_pitch = clampf(atan2(local_target.y - 0.75, horiz_dist), -0.25, 0.25)
	head_pivot.rotation.y = lerpf(head_pivot.rotation.y, target_yaw, idle_smooth)
	head_pivot.rotation.x = lerpf(head_pivot.rotation.x, target_pitch, idle_smooth)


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
		wait_timer = _roll_next_arrival_delay()
		visible = false
	else:
		_advance_waypoint()


func _roll_next_arrival_delay() -> float:
	var roll: float = randf()
	var quick_hi: float = maxf(quick_arrival_max, min_wait_time_at_start)
	var normal_hi: float = maxf(normal_arrival_max, quick_hi)
	var max_hi: float = maxf(max_wait_time_at_start, normal_hi)
	if roll < 0.28:
		return randf_range(min_wait_time_at_start, quick_hi)
	if roll < 0.70:
		return randf_range(quick_hi, normal_hi)
	return randf_range(normal_hi, max_hi)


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
	if audio_anomalous_whisper and audio_anomalous_whisper.playing:
		audio_anomalous_whisper.stop()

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
		_apply_material_to_paths(
			SHIRT_PATHS + INNER_SHIRT_PATHS + SKIN_PATHS + PANTS_PATHS + HAIR_PATHS + SHOE_PATHS + ACCESSORY_PATHS,
			_anomalous_body_mat
		)
		if _active_variation:
			_active_variation.apply_override_all(_anomalous_body_mat)
		_apply_material_to_paths(EYE_PATHS, _anomalous_eye_mat)
		if audio_anomalous_whisper and audio_anomalous_whisper.stream and not audio_anomalous_whisper.playing:
			audio_anomalous_whisper.pitch_scale = randf_range(0.88, 0.98)
			audio_anomalous_whisper.play()
	else:
		if audio_anomalous_whisper and audio_anomalous_whisper.playing:
			audio_anomalous_whisper.stop()
		_randomize_buyer_appearance()


func _on_anomalous_whisper_finished() -> void:
	if is_anomalous and visible and audio_anomalous_whisper:
		audio_anomalous_whisper.pitch_scale = randf_range(0.86, 0.98)
		audio_anomalous_whisper.play()


func dismiss_anomalous_buyer() -> void:
	if not is_at_door:
		return
	is_waiting_order = false
	is_at_door = false
	has_requested_order = false
	is_waiting = false
	is_anomalous = false
	if audio_anomalous_whisper and audio_anomalous_whisper.playing:
		audio_anomalous_whisper.stop()
	if OrderManager.instance:
		OrderManager.instance.clear_order()
	_advance_waypoint()


func _randomize_buyer_appearance() -> void:
	if is_anomalous:
		return

	_shirt_mat.albedo_color = BUYER_COLORS.pick_random()
	_inner_shirt_mat.albedo_color = INNER_SHIRT_COLORS.pick_random()
	_skin_mat.albedo_color = SKIN_COLORS.pick_random()
	_pants_mat.albedo_color = PANTS_COLORS.pick_random()
	_hair_mat.albedo_color = HAIR_COLORS.pick_random()
	_shoe_mat.albedo_color = Color(0.11, 0.11, 0.12)
	_sclera_mat.albedo_color = Color(0.88, 0.87, 0.84)
	_eye_mat.albedo_color = Color(0.09, 0.07, 0.06)

	_apply_material_to_paths(SHIRT_PATHS, _shirt_mat)
	_apply_material_to_paths(INNER_SHIRT_PATHS, _inner_shirt_mat)
	_apply_material_to_paths(SKIN_PATHS, _skin_mat)
	_apply_material_to_paths(PANTS_PATHS, _pants_mat)
	_apply_material_to_paths(HAIR_PATHS, _hair_mat)
	_apply_material_to_paths(SHOE_PATHS, _shoe_mat)
	_apply_material_to_paths(["HumanoidRoot/TorsoPivot/HeadPivot/ScleraLeft", "HumanoidRoot/TorsoPivot/HeadPivot/ScleraRight"], _sclera_mat)
	_apply_material_to_paths(EYE_PATHS, _eye_mat)
	for path: String in _accessory_default_mats:
		var m: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
		if m:
			m.material_override = _accessory_default_mats[path]
	_apply_random_variation()


func _apply_random_variation() -> void:
	_clear_active_variation()
	_set_paths_visible([
		"HumanoidRoot/TorsoPivot/HeadPivot/HairTopMesh",
		"HumanoidRoot/TorsoPivot/HeadPivot/HairBackMesh",
		"HumanoidRoot/TorsoPivot/HeadPivot/HairFringeMesh",
		"HumanoidRoot/TorsoPivot/LapelLeft",
		"HumanoidRoot/TorsoPivot/LapelRight",
		"HumanoidRoot/TorsoPivot/InnerShirtMesh",
	], true)
	if humanoid_root:
		humanoid_root.scale = Vector3.ONE
	if variation_scenes.is_empty():
		return

	var next_index: int = randi() % variation_scenes.size()
	if variation_scenes.size() > 1 and next_index == _last_variation_index:
		next_index = (next_index + 1 + (randi() % (variation_scenes.size() - 1))) % variation_scenes.size()
	_last_variation_index = next_index

	var scene: PackedScene = variation_scenes[next_index]
	if scene == null:
		return
	var variation: BuyerVariation = scene.instantiate() as BuyerVariation
	if variation == null:
		return

	_active_variation = variation
	variation.cache_default_materials()
	variation.apply_buyer_materials(_shirt_mat, _hair_mat, _pants_mat)

	if humanoid_root:
		humanoid_root.scale = Vector3(variation.width_scale, variation.height_scale, variation.width_scale)
	if variation.hide_default_hair:
		_set_paths_visible([
			"HumanoidRoot/TorsoPivot/HeadPivot/HairTopMesh",
			"HumanoidRoot/TorsoPivot/HeadPivot/HairBackMesh",
			"HumanoidRoot/TorsoPivot/HeadPivot/HairFringeMesh",
		], false)
	if variation.hide_lapels:
		_set_paths_visible([
			"HumanoidRoot/TorsoPivot/LapelLeft",
			"HumanoidRoot/TorsoPivot/LapelRight",
			"HumanoidRoot/TorsoPivot/InnerShirtMesh",
		], false)

	var head_attach: Node3D = variation.get_node_or_null("HeadAttachments") as Node3D
	if head_attach and head_pivot:
		variation.remove_child(head_attach)
		head_attach.owner = null
		head_pivot.add_child(head_attach)
		_active_head_attach = head_attach

	var torso_attach: Node3D = variation.get_node_or_null("TorsoAttachments") as Node3D
	if torso_attach and torso_pivot:
		variation.remove_child(torso_attach)
		torso_attach.owner = null
		torso_pivot.add_child(torso_attach)
		_active_torso_attach = torso_attach

	add_child(variation)


func _clear_active_variation() -> void:
	if is_instance_valid(_active_head_attach):
		_active_head_attach.queue_free()
	_active_head_attach = null
	if is_instance_valid(_active_torso_attach):
		_active_torso_attach.queue_free()
	_active_torso_attach = null
	if is_instance_valid(_active_variation):
		_active_variation.queue_free()
	_active_variation = null


func _set_paths_visible(paths: Array[String], is_vis: bool) -> void:
	for p: String in paths:
		var node: Node3D = get_node_or_null(p) as Node3D
		if node:
			node.visible = is_vis


func _apply_material_to_paths(paths: Array[String], mat: StandardMaterial3D) -> void:
	for p: String in paths:
		var m: MeshInstance3D = get_node_or_null(p) as MeshInstance3D
		if m:
			m.material_override = mat
