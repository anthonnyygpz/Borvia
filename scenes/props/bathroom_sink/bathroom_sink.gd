class_name BathroomSink
extends Node3D

signal water_toggled(is_running: bool)

const HANDLE_OPEN_ANGLE_DEGREES: float = 35.0

@onready var handle_pivot: Node3D = $Body/HandlePivot
@onready var water_stream: MeshInstance3D = $WaterStream
@onready var splash_particles: GPUParticles3D = $SplashParticles
@onready var interactable: Interactable = $Body/Interactable
@onready var audio_water: AudioStreamPlayer3D = $AudioPlayerWater
@onready var audio_faucet: AudioStreamPlayer3D = get_node_or_null("AudioPlayerFaucet")

var is_water_running: bool = false
var _tween: Tween = null
var _pulse_time: float = 0.0


func _ready() -> void:
	if interactable:
		interactable.interaction_executed.connect(_on_interaction_executed)
	if audio_water:
		audio_water.finished.connect(_on_water_audio_finished)
	_apply_water_state(false, false)
	_update_prompt()


func _process(delta: float) -> void:
	if not is_water_running:
		return
	_pulse_time += delta
	if water_stream:
		var wobble: float = 1.0 + sin(_pulse_time * 34.0) * 0.08
		water_stream.scale = Vector3(wobble, 1.0, wobble)


func toggle_water() -> void:
	is_water_running = not is_water_running
	_apply_water_state(is_water_running, true)
	_update_prompt()
	water_toggled.emit(is_water_running)


func _apply_water_state(running: bool, play_faucet_sfx: bool) -> void:
	if water_stream:
		water_stream.visible = running
	if splash_particles:
		splash_particles.emitting = running

	if play_faucet_sfx and audio_faucet and audio_faucet.stream:
		audio_faucet.pitch_scale = 1.04 if running else 0.92
		audio_faucet.play()

	if _tween and _tween.is_running():
		_tween.kill()
	if handle_pivot:
		var target_z: float = deg_to_rad(HANDLE_OPEN_ANGLE_DEGREES) if running else 0.0
		_tween = create_tween()
		_tween.set_ease(Tween.EASE_OUT)
		_tween.set_trans(Tween.TRANS_QUAD)
		_tween.tween_property(handle_pivot, "rotation:z", target_z, 0.2)

	if audio_water:
		if running:
			if not audio_water.playing:
				audio_water.play()
		else:
			audio_water.stop()


func _on_water_audio_finished() -> void:
	if is_water_running and audio_water:
		audio_water.play()


func _on_interaction_executed(_player: Node3D) -> void:
	toggle_water()


func _update_prompt() -> void:
	if not interactable:
		return
	interactable.prompt_message = "Cerrar llave del agua" if is_water_running else "Abrir llave del agua"
