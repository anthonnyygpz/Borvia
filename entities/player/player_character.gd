class_name PlayerCharacter
extends Node3D

@onready var body_root: Node3D = $BodyRoot
@onready var torso_pivot: Node3D = $BodyRoot/TorsoPivot
@onready var head_pivot: Node3D = $BodyRoot/TorsoPivot/HeadPivot
@onready var arm_left_pivot: Node3D = $BodyRoot/TorsoPivot/ArmLeftPivot
@onready var arm_right_pivot: Node3D = $BodyRoot/TorsoPivot/ArmRightPivot
@onready var elbow_left_pivot: Node3D = $BodyRoot/TorsoPivot/ArmLeftPivot/ElbowLeftPivot
@onready var elbow_right_pivot: Node3D = $BodyRoot/TorsoPivot/ArmRightPivot/ElbowRightPivot
@onready var leg_left_pivot: Node3D = $BodyRoot/LegLeftPivot
@onready var leg_right_pivot: Node3D = $BodyRoot/LegRightPivot
@onready var knee_left_pivot: Node3D = $BodyRoot/LegLeftPivot/KneeLeftPivot
@onready var knee_right_pivot: Node3D = $BodyRoot/LegRightPivot/KneeRightPivot

var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _body_base_y: float = 0.77
var _arms_fp_hidden: bool = false


func _ready() -> void:
	if body_root:
		_body_base_y = body_root.position.y


func set_arms_first_person_hidden(hidden: bool) -> void:
	if _arms_fp_hidden == hidden:
		return
	_arms_fp_hidden = hidden
	var target_layer: int = 1024 if hidden else 1
	_set_branch_layers(arm_left_pivot, target_layer)
	_set_branch_layers(arm_right_pivot, target_layer)


func _set_branch_layers(root: Node, target_layer: int) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		(root as MeshInstance3D).layers = target_layer
	for child: Node in root.get_children():
		_set_branch_layers(child, target_layer)


func update_locomotion(
	delta: float,
	horiz_speed: float,
	is_running: bool,
	on_floor: bool,
	carrying_box: bool,
	flashlight_on: bool,
) -> void:
	var smooth: float = 1.0 - exp(-12.0 * delta)
	var is_moving: bool = on_floor and horiz_speed > 0.2

	if is_moving:
		var freq: float = 4.2 if is_running else 3.5
		_walk_phase += delta * horiz_speed * freq
		var leg_amp: float = 0.56 if is_running else 0.42
		var leg_swing: float = sin(_walk_phase) * leg_amp
		var arm_swing: float = sin(_walk_phase) * (0.48 if is_running else 0.34)
		var left_knee: float = maxf(0.0, sin(_walk_phase - 0.5)) * (0.72 if is_running else 0.52)
		var right_knee: float = maxf(0.0, -sin(_walk_phase - 0.5)) * (0.72 if is_running else 0.52)

		if body_root:
			body_root.position.y = lerpf(body_root.position.y, _body_base_y + absf(sin(_walk_phase)) * 0.024, smooth)
		if torso_pivot:
			torso_pivot.rotation.y = lerpf(torso_pivot.rotation.y, -sin(_walk_phase) * 0.06, smooth)
			torso_pivot.rotation.x = lerpf(torso_pivot.rotation.x, 0.05 if is_running else 0.02, smooth)
		if leg_left_pivot:
			leg_left_pivot.rotation.x = lerpf(leg_left_pivot.rotation.x, -leg_swing, smooth)
		if leg_right_pivot:
			leg_right_pivot.rotation.x = lerpf(leg_right_pivot.rotation.x, leg_swing, smooth)
		if knee_left_pivot:
			knee_left_pivot.rotation.x = lerpf(knee_left_pivot.rotation.x, -left_knee, smooth)
		if knee_right_pivot:
			knee_right_pivot.rotation.x = lerpf(knee_right_pivot.rotation.x, -right_knee, smooth)
		_update_arms(smooth, arm_swing, carrying_box, flashlight_on)
	else:
		_idle_phase += delta * 1.8
		var idle_smooth: float = 1.0 - exp(-8.0 * delta)
		var breath: float = sin(_idle_phase) * 0.006
		if body_root:
			body_root.position.y = lerpf(body_root.position.y, _body_base_y + breath, idle_smooth)
		if torso_pivot:
			torso_pivot.rotation.y = lerpf(torso_pivot.rotation.y, 0.0, idle_smooth)
			torso_pivot.rotation.x = lerpf(torso_pivot.rotation.x, breath, idle_smooth)
		if leg_left_pivot:
			leg_left_pivot.rotation.x = lerpf(leg_left_pivot.rotation.x, 0.0, idle_smooth)
		if leg_right_pivot:
			leg_right_pivot.rotation.x = lerpf(leg_right_pivot.rotation.x, 0.0, idle_smooth)
		if knee_left_pivot:
			knee_left_pivot.rotation.x = lerpf(knee_left_pivot.rotation.x, 0.0, idle_smooth)
		if knee_right_pivot:
			knee_right_pivot.rotation.x = lerpf(knee_right_pivot.rotation.x, 0.0, idle_smooth)
		_update_arms(idle_smooth, 0.0, carrying_box, flashlight_on)


func _update_arms(smooth: float, swing: float, carrying_box: bool, flashlight_on: bool) -> void:
	var target_left_arm: float = 0.65 if carrying_box else swing
	var target_right_arm: float = 0.65 if carrying_box else (0.55 if flashlight_on else -swing)
	var target_left_elbow: float = 0.72 if carrying_box else (0.22 + maxf(0.0, swing) * 0.35)
	var target_right_elbow: float = 0.72 if carrying_box else (0.65 if flashlight_on else (0.22 + maxf(0.0, -swing) * 0.35))

	if arm_left_pivot:
		arm_left_pivot.rotation.x = lerpf(arm_left_pivot.rotation.x, target_left_arm, smooth)
	if arm_right_pivot:
		arm_right_pivot.rotation.x = lerpf(arm_right_pivot.rotation.x, target_right_arm, smooth)
	if elbow_left_pivot:
		elbow_left_pivot.rotation.x = lerpf(elbow_left_pivot.rotation.x, target_left_elbow, smooth)
	if elbow_right_pivot:
		elbow_right_pivot.rotation.x = lerpf(elbow_right_pivot.rotation.x, target_right_elbow, smooth)
