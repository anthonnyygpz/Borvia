extends Node3D

signal blackout_started
signal power_restored_event(by_player: Node3D)

@export var min_blackout_time: float = 35.0
@export var max_blackout_time: float = 75.0
@export var normal_ambient_energy: float = 0.08
@export var blackout_ambient_energy: float = 0.0
@export var normal_light_specular: float = 0.8
@export var power_lever: PowerLever

@onready var timer: Timer = get_node_or_null("TimerBlackout")
@onready var audio_lights_flicker: AudioStreamPlayer = get_node_or_null("AudioLightsFlicker")
@onready var open_sign: OpenSign = get_node_or_null("Props/OpenSign")
@onready var world_environment: WorldEnvironment = get_node_or_null("Environment/Sky/WorldEnvironment")
@onready var reflection_probe: ReflectionProbe = get_node_or_null("Environment/ReflectionProbeStore")

var is_blackout: bool = false


func _ready() -> void:
	randomize()
	_setup_power_lever()
	_setup_environment()
	if timer and not timer.timeout.is_connected(_on_blackout_start):
		timer.timeout.connect(_on_blackout_start)
	if open_sign and not open_sign.is_open:
		if not open_sign.store_opened.is_connected(_start_random_timer):
			open_sign.store_opened.connect(_start_random_timer)
	else:
		_start_random_timer()


func _setup_environment() -> void:
	_set_ambient_energy(normal_ambient_energy)
	_set_reflections_enabled(true)
	_set_lights_energy(1.0, 1.0)


func _setup_power_lever() -> void:
	if not power_lever:
		power_lever = get_node_or_null("Props/PowerLever") as PowerLever
	if power_lever and not power_lever.power_restored.is_connected(_on_power_restored):
		power_lever.power_restored.connect(_on_power_restored)


func _start_random_timer() -> void:
	if timer:
		timer.start(randf_range(min_blackout_time, max_blackout_time))


func trigger_blackout() -> void:
	_on_blackout_start()


func auto_restore_power() -> void:
	if not is_blackout:
		return
	if power_lever and not power_lever.is_power_on:
		power_lever.restore_power(null)
	else:
		_on_power_restored(null)


func trigger_paranormal_flicker() -> void:
	if is_blackout:
		return
	if audio_lights_flicker:
		audio_lights_flicker.play()
	var tween: Tween = create_tween()
	tween.tween_callback(func() -> void: _set_lights_energy(0.15, 0.2))
	tween.tween_interval(0.09)
	tween.tween_callback(func() -> void: _set_lights_energy(0.85, 0.8))
	tween.tween_interval(0.07)
	tween.tween_callback(func() -> void: _set_lights_energy(0.05, 0.0))
	tween.tween_interval(0.11)
	tween.tween_callback(func() -> void: _set_lights_energy(1.0, 1.0))


func _on_blackout_start() -> void:
	if is_blackout:
		return
	is_blackout = true
	_set_lights_energy(0.0, 0.0)
	_set_ambient_energy(blackout_ambient_energy)
	_set_reflections_enabled(false)
	if AudioManager.ambient_player:
		AudioManager.ambient_player.stop()

	if power_lever and power_lever.is_power_on:
		power_lever.trip_power()
	blackout_started.emit()


func _on_power_restored(player: Node3D = null) -> void:
	if not is_blackout:
		return
	is_blackout = false

	_flicker_restore_lights()
	AudioManager.enter_store()
	_start_random_timer()
	power_restored_event.emit(player)


func _flicker_restore_lights() -> void:
	var tween: Tween = create_tween()
	tween.tween_callback(func() -> void:
		_set_lights_energy(0.3, 0.3)
		_set_ambient_energy(normal_ambient_energy * 0.4)
		_set_reflections_enabled(true)
	)
	tween.tween_interval(0.08)
	tween.tween_callback(func() -> void:
		_set_lights_energy(0.0, 0.0)
		_set_ambient_energy(blackout_ambient_energy)
		_set_reflections_enabled(false)
	)
	tween.tween_interval(0.06)
	tween.tween_callback(func() -> void:
		_set_lights_energy(0.65, 0.65)
		_set_ambient_energy(normal_ambient_energy * 0.7)
		_set_reflections_enabled(true)
	)
	tween.tween_interval(0.06)
	tween.tween_callback(func() -> void:
		_set_lights_energy(1.0, 1.0)
		_set_ambient_energy(normal_ambient_energy)
		_set_reflections_enabled(true)
	)


func _set_lights_energy(energy: float, specular_mult: float = 1.0) -> void:
	_recursively_set_lights(self, energy, specular_mult)


func _set_ambient_energy(energy: float) -> void:
	if not world_environment:
		world_environment = get_node_or_null("Environment/Sky/WorldEnvironment") as WorldEnvironment
	if world_environment and world_environment.environment:
		world_environment.environment.ambient_light_energy = energy


func _set_reflections_enabled(enabled: bool) -> void:
	if not world_environment:
		world_environment = get_node_or_null("Environment/Sky/WorldEnvironment") as WorldEnvironment
	if world_environment and world_environment.environment:
		var env: Environment = world_environment.environment
		env.ssr_enabled = enabled
		env.reflected_light_source = (
			Environment.REFLECTION_SOURCE_SKY if enabled else Environment.REFLECTION_SOURCE_DISABLED
		)

	if not reflection_probe:
		reflection_probe = get_node_or_null("Environment/ReflectionProbeStore") as ReflectionProbe
	if reflection_probe:
		reflection_probe.visible = enabled
		reflection_probe.intensity = 1.0 if enabled else 0.0


func _recursively_set_lights(node: Node, energy: float, specular_mult: float = 1.0) -> void:
	if node.is_in_group("flashlight") or node.is_in_group("exclude_blackout"):
		return

	if node is OmniLight3D or node is SpotLight3D:
		node.light_energy = energy
		node.light_specular = normal_light_specular * specular_mult

	for child: Node in node.get_children():
		_recursively_set_lights(child, energy, specular_mult)
