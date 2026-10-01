@tool
extends MultiMeshInstance3D

@export var columns_x: int = 5
@export var rows_z: int = 5
@export var spacing: float = 2.0
@export var fixed_height: float = 0.0

@export var update_grid: bool = false:
	set(value):
		_build_grid()

func _build_grid():
	if not multimesh:
		print("Primero asigna un MultiMesh en el inspector.")
		return
		
	multimesh.instance_count = columns_x * rows_z
	
	var index = 0
	for x in range(columns_x):
		for z in range(rows_z):
			# Calculamos la posición en X y Z, manteniendo la Y fija
			var pos = Vector3(x * spacing, fixed_height, z * spacing)
			var t = Transform3D(Basis(), pos)
			
			multimesh.set_instance_transform(index, t)
			index += 1
