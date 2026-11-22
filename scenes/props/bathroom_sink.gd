class_name BathroomSink
extends Node3D

signal water_toggled(is_running: bool)

const HANDLE_OPEN_ANGLE_DEGREES: float = 35.0
const WATER_SAMPLE_RATE: float = 22050.0

@onready var handle_pivot: Node3D = $Body/HandlePivot
@onready var water_stream: MeshInstance3D = $WaterStream
@onready var splash_particles: GPUParticles3D = $SplashParticles
@onready var interactable: Interactable = $Body/Interactable
@onready var audio_player: AudioStreamPlayer3D = $AudioPlayerWater

var is_water_running: bool = false
var _tween: Tween = null
var _playback: AudioStreamGeneratorPlayback = null
var _rng := RandomNumberGenerator.new()
var _lp_state: float = 0.0
var _pulse_time: float = 0.0


func _ready() -> void:
	_rng.randomize()
	if interactable:
		interactable.interaction_executed.connect(_on_interaction_executed)
	_setup_water_audio()
	_apply_water_state(false)
	_update_prompt()


func _process(delta: float) -> void:
	if not is_water_running:
		return
	_pulse_time += delta
	if water_stream:
		var wobble: float = 1.0 + sin(_pulse_time * 34.0) * 0.08
		water_stream.scale = Vector3(wobble, 1.0, wobble)
	_fill_water_audio_buffer()


func toggle_water() -> void:
	is_water_running = not is_water_running
	_apply_water_state(is_water_running)
	_update_prompt()
	water_toggled.emit(is_water_running)


func _apply_water_state(running: bool) -> void:
	if water_stream:
		water_stream.visible = running
	if splash_particles:
		splash_particles.emitting = running

	if _tween and _tween.is_running():
		_tween.kill()
	if handle_pivot:
		var target_z: float = deg_to_rad(HANDLE_OPEN_ANGLE_DEGREES) if running else 0.0
		_tween = create_tween()
		_tween.set_ease(Tween.EASE_OUT)
		_tween.set_trans(Tween.TRANS_QUAD)
		_tween.tween_property(handle_pivot, "rotation:z", target_z, 0.2)

	if audio_player:
		if running:
			if not audio_player.playing:
				audio_player.play()
			_playback = audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
		else:
			audio_player.stop()
			_playback = null


func _setup_water_audio() -> void:
	if audio_player == null:
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = WATER_SAMPLE_RATE
	gen.buffer_length = 0.15
	audio_player.stream = gen


func _fill_water_audio_buffer() -> void:
	if _playback == null:
		return
	var frames_available: int = _playback.get_frames_available()
	for _i: int in frames_available:
		var white: float = _rng.randf_range(-1.0, 1.0)
		_lp_state = lerpf(_lp_state, white, 0.22)
		var sample: float = _lp_state * 0.18
		_playback.push_frame(Vector2(sample, sample))


func _on_interaction_executed(_player: Node3D) -> void:
	toggle_water()


func _update_prompt() -> void:
	if not interactable:
		return
	interactable.prompt_message = "Cerrar llave del agua" if is_water_running else "Abrir llave del agua"
