extends Node3D

var timer: Timer

func _ready() -> void:
	randomize()
	timer = Timer.new()
	timer.one_shot = true
	timer.timeout.connect(_on_blackout_start)
	add_child(timer)
	
	_start_random_timer()

func _start_random_timer() -> void:
	# Temporizador entre 20 y 30 segundos
	var time = randf_range(20.0, 30.0)
	timer.start(time)

func _on_blackout_start() -> void:
	# Apagar las luces interiores (OmniLight y SpotLight, sin afectar al Sol)
	_set_lights_energy(0.0)
	
	# Detener el ambiente
	AudioManager.ambient_player.stop()
	
	# Programar que regrese la luz entre 7 y 10 segundos
	var time_off = randf_range(7.0, 10.0)
	get_tree().create_timer(time_off).timeout.connect(_on_blackout_end)

func _on_blackout_end() -> void:
	# Devolver las luces y ambiente
	_set_lights_energy(1.0) 
	AudioManager.enter_store()
	
	# Reiniciar el ciclo
	_start_random_timer()

func _set_lights_energy(energy: float) -> void:
	_recursively_set_lights(self, energy)

func _recursively_set_lights(node: Node, energy: float) -> void:
	if node.is_in_group("flashlight"):
		return

	if node is OmniLight3D or node is SpotLight3D:
		node.light_energy = energy
	
	for child in node.get_children():
		_recursively_set_lights(child, energy)
