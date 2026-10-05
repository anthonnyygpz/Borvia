@tool
extends MultiMeshInstance3D

@export var columns_x: int = 5:
	set(value):
		columns_x = value
		_build_grid()

@export var rows_z: int = 5:
	set(value):
		rows_z = value
		_build_grid()

@export var spacing: float = 2.0:
	set(value):
		spacing = value
		_build_grid()

@export var fixed_height: float = 0.0:
	set(value):
		fixed_height = value
		_build_grid()

@export var mesh_resource: ArrayMesh:
	set(value):
		mesh_resource = value
		_setup_multimesh()

func _ready():
	_setup_multimesh()
	_build_grid()

func _enter_tree():
	_setup_multimesh()
	_build_grid()

func _setup_multimesh():
	if not multimesh:
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
	
	if mesh_resource:
		multimesh.mesh = mesh_resource
		_build_grid()

func _build_grid():
	if not multimesh or not multimesh.mesh:
		return
	
	var instance_count = columns_x * rows_z
	multimesh.instance_count = instance_count
	
	var index = 0
	for x in range(columns_x):
		for z in range(rows_z):
			var pos = Vector3(x * spacing, fixed_height, z * spacing)
			var t = Transform3D(Basis(), pos)
			multimesh.set_instance_transform(index, t)
			index += 1
