@tool
extends EditorScenePostImport

const BONE_MAP: Dictionary = {
	"spine": "Hips",
	"spine.001": "LowerSpine",
	"spine.002": "MidSpine",
	"spine.003": "Chest",
	"spine.004": "Neck",
	"spine.005": "Head",
	"spine.006_end": "HeadTip",
	"headfront": "Face",
	"thigh.L": "LeftThigh",
	"thigh.R": "RightThigh",
	"shin.L": "LeftShin",
	"shin.R": "RightShin",
	"foot.L": "LeftFoot",
	"foot.R": "RightFoot",
	"toe.L": "LeftToes",
	"toe.L_end": "LeftToesTip",
	"toe.R": "RightToes",
	"toe.R_end": "RightToesTip",
	"shoulder.L": "LeftShoulder",
	"shoulder.R": "RightShoulder",
	"upper_arm.L": "LeftUpperArm",
	"upper_arm.R": "RightUpperArm",
	"forearm.L": "LeftForearm",
	"forearm.R": "RightForearm",
	"hand.L": "LeftHand",
	"hand.R": "RightHand",
	"thumb.01.L": "LeftThumb1",
	"thumb.02.L": "LeftThumb2",
	"thumb.03.L": "LeftThumb3",
	"thumb.03.L_end": "LeftThumbTip",
	"thumb.01.R": "RightThumb1",
	"thumb.02.R": "RightThumb2",
	"thumb.03.R": "RightThumb3",
	"thumb.03.R_end": "RightThumbTip",
	"f_index.01.L": "LeftIndex1",
	"f_index.02.L": "LeftIndex2",
	"f_index.03.L": "LeftIndex3",
	"f_index.03.L_end": "LeftIndexTip",
	"f_index.01.R": "RightIndex1",
	"f_index.02.R": "RightIndex2",
	"f_index.03.R": "RightIndex3",
	"f_index.03.R_end": "RightIndexTip",
	"f_middle.01.L": "LeftMiddle1",
	"f_middle.02.L": "LeftMiddle2",
	"f_middle.03.L": "LeftMiddle3",
	"f_middle.03.L_end": "LeftMiddleTip",
	"f_middle.01.R": "RightMiddle1",
	"f_middle.02.R": "RightMiddle2",
	"f_middle.03.R": "RightMiddle3",
	"f_middle.03.R_end": "RightMiddleTip",
	"f_ring.01.L": "LeftRing1",
	"f_ring.02.L": "LeftRing2",
	"f_ring.03.L": "LeftRing3",
	"f_ring.03.L_end": "LeftRingTip",
	"f_ring.01.R": "RightRing1",
	"f_ring.02.R": "RightRing2",
	"f_ring.03.R": "RightRing3",
	"f_ring.03.R_end": "RightRingTip",
	"f_pinky.01.L": "LeftPinky1",
	"f_pinky.02.L": "LeftPinky2",
	"f_pinky.03.L": "LeftPinky3",
	"f_pinky.03.L_end": "LeftPinkyTip",
	"f_pinky.01.R": "RightPinky1",
	"f_pinky.02.R": "RightPinky2",
	"f_pinky.03.R": "RightPinky3",
	"f_pinky.03.R_end": "RightPinkyTip",
}


func _post_import(scene: Node) -> Object:
	_rename_recursive(scene)
	return scene


func _rename_recursive(node: Node) -> void:
	if node is Skeleton3D:
		var skel: Skeleton3D = node as Skeleton3D
		for i: int in range(skel.get_bone_count()):
			var old_name: String = skel.get_bone_name(i)
			if BONE_MAP.has(old_name):
				skel.set_bone_name(i, String(BONE_MAP[old_name]))
	elif node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.skin:
			for j: int in range(mi.skin.get_bind_count()):
				var bind_name: String = String(mi.skin.get_bind_name(j))
				if BONE_MAP.has(bind_name):
					mi.skin.set_bind_name(j, StringName(BONE_MAP[bind_name]))
	elif node is AnimationPlayer:
		var ap: AnimationPlayer = node as AnimationPlayer
		for anim_name: StringName in ap.get_animation_list():
			var anim: Animation = ap.get_animation(anim_name)
			if anim == null:
				continue
			for t: int in range(anim.get_track_count()):
				var raw_path: String = String(anim.track_get_path(t))
				var colon: int = raw_path.find(":")
				if colon == -1:
					continue
				var node_part: String = raw_path.substr(0, colon)
				var bone_part: String = raw_path.substr(colon + 1)
				if BONE_MAP.has(bone_part):
					anim.track_set_path(t, NodePath(node_part + ":" + String(BONE_MAP[bone_part])))
	for child: Node in node.get_children():
		_rename_recursive(child)
