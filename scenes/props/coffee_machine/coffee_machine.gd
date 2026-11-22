class_name CoffeeMachine
extends StaticBody3D

signal haunted_coffee_violated

enum BrewState {
	IDLE,
	BREWING,
	READY,
}

const BREW_DURATION: float = 3.2

@export var product_name: String = "Café"

@onready var interactable: Interactable = $Interactable
@onready var active_cup: MeshInstance3D = $ActiveCup
@onready var coffee_stream: MeshInstance3D = $CoffeeStream
@onready var steam_particles: GPUParticles3D = $SteamParticles
@onready var status_led: MeshInstance3D = $StatusLed
@onready var brew_light: OmniLight3D = $BrewLight
@onready var audio_brew: AudioStreamPlayer3D = $AudioBrew

var is_haunted: bool = false
var _state: BrewState = BrewState.IDLE
var _brew_timer: float = 0.0
var _haunt_timer: float = 0.0
var _led_mat: StandardMaterial3D = null


func start_haunted_brew(duration: float = 12.0) -> void:
	is_haunted = true
	_haunt_timer = duration
	_brew_timer = duration
	_set_state(BrewState.BREWING)
	if brew_light:
		brew_light.light_color = Color(0.95, 0.12, 0.08)
		brew_light.light_energy = 1.25
	if _led_mat:
		_led_mat.emission = Color(1.0, 0.08, 0.06)
		_led_mat.emission_energy_multiplier = 4.2
	if audio_brew:
		audio_brew.pitch_scale = 0.68
		audio_brew.play()
	if interactable:
		interactable.action_enabled = true
		interactable.prompt_message = "Recoger café"


func stop_haunted_brew() -> void:
	if not is_haunted:
		return
	is_haunted = false
	_haunt_timer = 0.0
	if brew_light:
		brew_light.light_color = Color(1.0, 0.72, 0.42)
	if audio_brew:
		audio_brew.pitch_scale = 1.0
	_set_state(BrewState.IDLE)


func _ready() -> void:
	if status_led and status_led.material_override is StandardMaterial3D:
		_led_mat = (status_led.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		status_led.material_override = _led_mat

	if interactable:
		interactable.interaction_executed.connect(_on_interacted)

	_set_state(BrewState.IDLE)


func _on_interacted(player: Node3D) -> void:
	if is_haunted:
		stop_haunted_brew()
		haunted_coffee_violated.emit()
		return
	match _state:
		BrewState.IDLE:
			_brew_timer = BREW_DURATION
			_set_state(BrewState.BREWING)
		BrewState.BREWING:
			return
		BrewState.READY:
			_collect_coffee(player)
			_set_state(BrewState.IDLE)


func _collect_coffee(player: Node3D) -> void:
	if OrderManager.instance and OrderManager.instance.is_product_needed(product_name):
		OrderManager.instance.collect_product(product_name)
		if player and player.has_method("play_product_sound"):
			player.call("play_product_sound", product_name, false)
		elif player and player.has_method("play_interact_sound"):
			player.call("play_interact_sound", 1.08)
	elif player and player.has_method("pickup_coffee"):
		player.call("pickup_coffee")
	elif player and player.has_method("play_interact_sound"):
		player.call("play_interact_sound", 1.08)


func _set_state(next_state: BrewState) -> void:
	_state = next_state
	var is_brewing: bool = _state == BrewState.BREWING
	var is_ready: bool = _state == BrewState.READY

	if active_cup:
		active_cup.visible = is_brewing or is_ready
	if coffee_stream:
		coffee_stream.visible = is_brewing
	if steam_particles:
		steam_particles.emitting = is_brewing or is_ready
	if brew_light:
		brew_light.light_energy = 0.7 if is_brewing else (0.42 if is_ready else 0.14)
	if _led_mat:
		if is_ready:
			_led_mat.emission = Color(0.22, 0.95, 0.35)
			_led_mat.emission_energy_multiplier = 2.8
		elif is_brewing:
			_led_mat.emission = Color(1.0, 0.65, 0.12)
			_led_mat.emission_energy_multiplier = 2.4
		else:
			_led_mat.emission = Color(0.9, 0.35, 0.1)
			_led_mat.emission_energy_multiplier = 1.4
	if interactable:
		interactable.action_enabled = not is_brewing
		match _state:
			BrewState.IDLE:
				interactable.prompt_message = "Servir café"
			BrewState.BREWING:
				interactable.prompt_message = "Sirviendo café..."
			BrewState.READY:
				interactable.prompt_message = "Recoger café"
	if audio_brew:
		if is_brewing:
			audio_brew.play()
		else:
			audio_brew.stop()


func _process(delta: float) -> void:
	if is_haunted:
		_haunt_timer -= delta
		if brew_light:
			brew_light.light_energy = 1.1 + sin(Time.get_ticks_msec() * 0.012) * 0.35
		if _haunt_timer <= 0.0:
			stop_haunted_brew()
		return
	if _state != BrewState.BREWING:
		return
	_brew_timer -= delta
	if _brew_timer <= 0.0:
		_set_state(BrewState.READY)
