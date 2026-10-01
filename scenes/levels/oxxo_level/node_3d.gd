@tool
extends Node3D

@export var columns_x: int = 5
@export var rows_z: int = 5
@export var spacing: float = 2.0
@export var fixed_height: float = 2.0

@export var update_grid: bool = false:
	set(value):
		_build_lights()

func _build_lights():
	# Limpiar luces creadas anteriormente
	for child in get_children():
		child.queue_free()
		
	# Generar la nueva cuadrícula
	for x in range(columns_x):
		for z in range(rows_z):
			var light = OmniLight3D.new()
			# Puedes ajustar propiedades como color o energía aquí
			# light.light_energy = 1.5 
			
			light.position = Vector3(x * spacing, fixed_height, z * spacing)
			add_child(light)
			
			# Esto obliga a que los nodos se guarden en la escena y sean visibles en el árbol
			if Engine.is_editor_hint():
				light.owner = get_tree().edited_scene_root
