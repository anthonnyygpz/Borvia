class_name CoffeeMachine
extends StaticBody3D

enum BrewState {
	IDLE,
	BREWING,
	READY,
}

const BREW_DURATION: float = 3.2
const AUDIO_SAMPLE_RATE: float = 22050.0
const AUDIO_FRAME_BUDGET: int = 1024

@export var product_name: String = "Café"

@onready var interactable: Interactable = $Interactable
@onready var active_cup: MeshInstance3D = $ActiveCup
@onready var coffee_stream: MeshInstance3D = $CoffeeStream
@onready var steam_particles: GPUParticles3D = $SteamParticles
@onready var status_led: MeshInstance3D = $StatusLed
@onready var brew_light: OmniLight3D = $BrewLight
@onready var audio_brew: AudioStreamPlayer3D = $AudioBrew

var _state: BrewState = BrewState.IDLE
var _brew_timer: float = 0.0
var _playback: AudioStreamGeneratorPlayback = null
var _rng := RandomNumberGenerator.new()
var _lp_state: float = 0.0
var _led_mat: StandardMaterial3D = null


func _ready() -> void:
	_rng.randomize()
	if status_led and status_led.material_override is StandardMaterial3D:
		_led_mat = (status_led.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		status_led.material_override = _led_mat

	if audio_brew:
		var gen := AudioStreamGenerator.new()
		gen.mix_rate = AUDIO_SAMPLE_RATE
		gen.buffer_length = 0.2
		audio_brew.stream = gen

	if interactable:
		interactable.interaction_executed.connect(_on_interacted)

	_set_state(BrewState.IDLE)


func _on_interacted(player: Node3D) -> void:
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
		if player and player.has_method("play_interact_sound"):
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
			_playback = audio_brew.get_stream_playback() as AudioStreamGeneratorPlayback
		else:
			audio_brew.stop()
			_playback = null


func _process(delta: float) -> void:
	if _state != BrewState.BREWING:
		return
	_brew_timer -= delta
	if _brew_timer <= 0.0:
		_set_state(BrewState.READY)
		return
	_fill_brew_audio()


func _fill_brew_audio() -> void:
	if _playback == null:
		return
	var frames: int = mini(_playback.get_frames_available(), AUDIO_FRAME_BUDGET)
	for _i: int in frames:
		var white: float = _rng.randf_range(-1.0, 1.0)
		_lp_state = lerpf(_lp_state, white, 0.16)
		var sample: float = (_lp_state * 0.55 + white * 0.12) * 0.24
		_playback.push_frame(Vector2(sample, sample))
