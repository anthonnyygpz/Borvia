@tool
extends EditorScenePostImport

const BONE_MAP: Dictionary = {
	"spine": "Cadera",
	"spine.001": "EspaldaBaja",
	"spine.002": "EspaldaMedia",
	"spine.003": "Pecho",
	"spine.004": "Cuello",
	"spine.005": "Cabeza",
	"spine.006_end": "CabezaPunta",
	"headfront": "Rostro",
	"thigh.L": "Muslo_Izq",
	"thigh.R": "Muslo_Der",
	"shin.L": "Rodilla_Izq",
	"shin.R": "Rodilla_Der",
	"foot.L": "Pie_Izq",
	"foot.R": "Pie_Der",
	"toe.L": "DedosPie_Izq",
	"toe.L_end": "PuntaPie_Izq",
	"toe.R": "DedosPie_Der",
	"toe.R_end": "PuntaPie_Der",
	"shoulder.L": "Hombro_Izq",
	"shoulder.R": "Hombro_Der",
	"upper_arm.L": "Brazo_Izq",
	"upper_arm.R": "Brazo_Der",
	"forearm.L": "Antebrazo_Izq",
	"forearm.R": "Antebrazo_Der",
	"hand.L": "Mano_Izq",
	"hand.R": "Mano_Der",
	"thumb.01.L": "Pulgar_1_Izq",
	"thumb.02.L": "Pulgar_2_Izq",
	"thumb.03.L": "Pulgar_3_Izq",
	"thumb.03.L_end": "Pulgar_Punta_Izq",
	"thumb.01.R": "Pulgar_1_Der",
	"thumb.02.R": "Pulgar_2_Der",
	"thumb.03.R": "Pulgar_3_Der",
	"thumb.03.R_end": "Pulgar_Punta_Der",
	"f_index.01.L": "Indice_1_Izq",
	"f_index.02.L": "Indice_2_Izq",
	"f_index.03.L": "Indice_3_Izq",
	"f_index.03.L_end": "Indice_Punta_Izq",
	"f_index.01.R": "Indice_1_Der",
	"f_index.02.R": "Indice_2_Der",
	"f_index.03.R": "Indice_3_Der",
	"f_index.03.R_end": "Indice_Punta_Der",
	"f_middle.01.L": "Medio_1_Izq",
	"f_middle.02.L": "Medio_2_Izq",
	"f_middle.03.L": "Medio_3_Izq",
	"f_middle.03.L_end": "Medio_Punta_Izq",
	"f_middle.01.R": "Medio_1_Der",
	"f_middle.02.R": "Medio_2_Der",
	"f_middle.03.R": "Medio_3_Der",
	"f_middle.03.R_end": "Medio_Punta_Der",
	"f_ring.01.L": "Anular_1_Izq",
	"f_ring.02.L": "Anular_2_Izq",
	"f_ring.03.L": "Anular_3_Izq",
	"f_ring.03.L_end": "Anular_Punta_Izq",
	"f_ring.01.R": "Anular_1_Der",
	"f_ring.02.R": "Anular_2_Der",
	"f_ring.03.R": "Anular_3_Der",
	"f_ring.03.R_end": "Anular_Punta_Der",
	"f_pinky.01.L": "Menique_1_Izq",
	"f_pinky.02.L": "Menique_2_Izq",
	"f_pinky.03.L": "Menique_3_Izq",
	"f_pinky.03.L_end": "Menique_Punta_Izq",
	"f_pinky.01.R": "Menique_1_Der",
	"f_pinky.02.R": "Menique_2_Der",
	"f_pinky.03.R": "Menique_3_Der",
	"f_pinky.03.R_end": "Menique_Punta_Der",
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
