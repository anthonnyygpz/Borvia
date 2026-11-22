class_name BuyerVariation
extends Node3D

@export var height_scale: float = 1.0
@export var width_scale: float = 1.0
@export var hide_default_hair: bool = false
@export var hide_lapels: bool = false
@export var shirt_mesh_paths: Array[NodePath] = []
@export var hair_mesh_paths: Array[NodePath] = []
@export var pants_mesh_paths: Array[NodePath] = []

var _all_meshes: Array[MeshInstance3D] = []
var _shirt_meshes: Array[MeshInstance3D] = []
var _hair_meshes: Array[MeshInstance3D] = []
var _pants_meshes: Array[MeshInstance3D] = []
var _default_materials: Dictionary[MeshInstance3D, Material] = {}


func cache_default_materials() -> void:
	_all_meshes.clear()
	_shirt_meshes.clear()
	_hair_meshes.clear()
	_pants_meshes.clear()
	_default_materials.clear()
	_collect_meshes(self, _all_meshes)
	for mesh_node: MeshInstance3D in _all_meshes:
		if mesh_node.material_override:
			_default_materials[mesh_node] = mesh_node.material_override
	_resolve_mesh_paths(shirt_mesh_paths, _shirt_meshes)
	_resolve_mesh_paths(hair_mesh_paths, _hair_meshes)
	_resolve_mesh_paths(pants_mesh_paths, _pants_meshes)


func apply_buyer_materials(
	shirt_mat: StandardMaterial3D,
	hair_mat: StandardMaterial3D,
	pants_mat: StandardMaterial3D,
) -> void:
	for mesh_node: MeshInstance3D in _default_materials:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = _default_materials[mesh_node]
	for mesh_node: MeshInstance3D in _shirt_meshes:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = shirt_mat
	for mesh_node: MeshInstance3D in _hair_meshes:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = hair_mat
	for mesh_node: MeshInstance3D in _pants_meshes:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = pants_mat


func apply_override_all(mat: Material) -> void:
	for mesh_node: MeshInstance3D in _all_meshes:
		if is_instance_valid(mesh_node):
			mesh_node.material_override = mat


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child, out)


func _resolve_mesh_paths(paths: Array[NodePath], out: Array[MeshInstance3D]) -> void:
	for path: NodePath in paths:
		var mesh_node: MeshInstance3D = get_node_or_null(path) as MeshInstance3D
		if mesh_node:
			out.append(mesh_node)
