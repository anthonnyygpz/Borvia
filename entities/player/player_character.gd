class_name PlayerCharacter
extends Node3D

const FIRST_PERSON_VISIBLE_LAYER: int = 1

@onready var body_root: Node3D = $BodyRoot
@onready var player_model: Node3D = $BodyRoot/PlayerModel

var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _body_base_y: float = 0.0
var _hand_attachments: Dictionary = {}


func _ready() -> void:
	if body_root:
		_body_base_y = body_root.position.y
	if player_model:
		_apply_render_layer(player_model, FIRST_PERSON_VISIBLE_LAYER)
		_hide_head_for_first_person()
		get_right_hand_attachment()
		get_left_hand_attachment()


func get_right_hand_attachment() -> BoneAttachment3D:
	return get_hand_attachment("RightHand")


func get_left_hand_attachment() -> BoneAttachment3D:
	return get_hand_attachment("LeftHand")


func get_skeleton_scale_compensation() -> float:
	var skel: Skeleton3D = _get_skeleton()
	if skel == null:
		return 1.0
	var parent_n: Node3D = skel.get_parent() as Node3D
	if parent_n and parent_n.scale.x > 0.0001 and parent_n.scale.x < 0.1:
		return 1.0 / parent_n.scale.x
	return 1.0


func _get_skeleton() -> Skeleton3D:
	if player_model == null:
		return null
	var skel: Skeleton3D = player_model.get_node_or_null("Armature/Skeleton3D") as Skeleton3D
	if skel == null:
		skel = player_model.get_node_or_null("SmartRigArmature/Skeleton3D") as Skeleton3D
	return skel


func _hide_head_for_first_person() -> void:
	var skel: Skeleton3D = _get_skeleton()
	if skel == null:
		return
	for bn: String in ["Head", "neck"]:
		var idx: int = skel.find_bone(bn)
		if idx != -1:
			skel.set_bone_pose_scale(idx, Vector3(0.001, 0.001, 0.001))


func get_hand_attachment(bone_name: String) -> BoneAttachment3D:
	if _hand_attachments.has(bone_name) and is_instance_valid(_hand_attachments[bone_name]):
		return _hand_attachments[bone_name] as BoneAttachment3D
	var skel: Skeleton3D = _get_skeleton()
	if skel == null:
		return null
	var node_name: String = "HandAttachment_" + bone_name.replace(".", "_")
	var existing: BoneAttachment3D = skel.get_node_or_null(node_name) as BoneAttachment3D
	if existing:
		_hand_attachments[bone_name] = existing
		return existing
	var attachment := BoneAttachment3D.new()
	attachment.name = node_name
	attachment.bone_name = bone_name
	skel.add_child(attachment)
	_hand_attachments[bone_name] = attachment
	return attachment


func set_arms_first_person_hidden(_hidden: bool) -> void:
	pass


func update_locomotion(
	delta: float,
	horiz_speed: float,
	is_running: bool,
	on_floor: bool,
	_carrying_box: bool,
	_flashlight_on: bool,
	stabilize_hands: bool = false,
) -> void:
	if body_root == null:
		return

	var smooth: float = 1.0 - exp(-12.0 * delta)
	var is_moving: bool = on_floor and horiz_speed > 0.2

	if is_moving and not stabilize_hands:
		var freq: float = 4.2 if is_running else 3.5
		_walk_phase += delta * horiz_speed * freq
		var bob: float = absf(sin(_walk_phase)) * (0.012 if is_running else 0.008)
		var sway: float = -sin(_walk_phase) * (0.014 if is_running else 0.009)
		var lean: float = 0.015 if is_running else 0.006
		body_root.position.y = lerpf(body_root.position.y, _body_base_y + bob, smooth)
		body_root.rotation.y = lerpf(body_root.rotation.y, sway, smooth)
		body_root.rotation.x = lerpf(body_root.rotation.x, lean, smooth)
	else:
		_idle_phase += delta * 1.8
		var idle_smooth: float = 1.0 - exp(-10.0 * delta)
		var breath: float = sin(_idle_phase) * (0.0015 if stabilize_hands else 0.004)
		body_root.position.y = lerpf(body_root.position.y, _body_base_y + breath, idle_smooth)
		body_root.rotation.y = lerpf(body_root.rotation.y, 0.0, idle_smooth)
		body_root.rotation.x = lerpf(body_root.rotation.x, 0.0, idle_smooth)


func _apply_render_layer(node: Node, target_layer: int) -> void:
	if node is MeshInstance3D:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		mesh_instance.layers = target_layer
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_apply_render_layer(child, target_layer)
