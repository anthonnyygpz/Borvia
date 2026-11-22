class_name Microwave
extends StaticBody3D

signal haunted_microwave_violated

const DOOR_OPEN_ANGLE_DEG: float = -100.0
const DOOR_ANIM_DURATION: float = 0.28

@onready var door_pivot: Node3D = $DoorPivot
@onready var interior_light: OmniLight3D = $InteriorLight
@onready var interactable: Interactable = $Interactable

var is_haunted: bool = false
var _is_open: bool = false
var _haunt_timer: float = 0.0
var _normal_light_color: Color = Color(1.0, 0.9, 0.72)
var _door_tween: Tween = null
var _haunt_audio: AudioStreamPlayer3D = null


func _ready() -> void:
	if interactable:
		interactable.interaction_executed.connect(_on_interacted)
		interactable.prompt_message = "Abrir microondas"
	if interior_light:
		_normal_light_color = interior_light.light_color
		interior_light.light_energy = 0.0


func start_haunted_cycle(duration: float = 12.0, hum_stream: AudioStream = null) -> void:
	is_haunted = true
	_haunt_timer = duration
	if _is_open:
		_set_door_open(false)
	if interior_light:
		interior_light.light_color = Color(1.0, 0.08, 0.05)
		interior_light.light_energy = 1.8
	if hum_stream != null:
		if _haunt_audio == null:
			_haunt_audio = AudioStreamPlayer3D.new()
			_haunt_audio.name = "AudioHauntedMicrowave"
			_haunt_audio.max_distance = 14.0
			_haunt_audio.volume_db = -3.0
			_haunt_audio.bus = &"SFX"
			add_child(_haunt_audio)
		_haunt_audio.stream = hum_stream
		_haunt_audio.pitch_scale = 0.58
		_haunt_audio.play()


func stop_haunted_cycle() -> void:
	if not is_haunted:
		return
	is_haunted = false
	_haunt_timer = 0.0
	if _haunt_audio and _haunt_audio.playing:
		_haunt_audio.stop()
	if interior_light:
		interior_light.light_color = _normal_light_color
		interior_light.light_energy = 0.85 if _is_open else 0.0


func _process(delta: float) -> void:
	if not is_haunted:
		return
	_haunt_timer -= delta
	if interior_light:
		interior_light.light_energy = 1.45 + sin(Time.get_ticks_msec() * 0.016) * 0.65
	if _haunt_timer <= 0.0:
		stop_haunted_cycle()


func _on_interacted(_player: Node3D) -> void:
	if is_haunted:
		stop_haunted_cycle()
		_set_door_open(true)
		haunted_microwave_violated.emit()
		return
	_set_door_open(not _is_open)


func _set_door_open(open_state: bool) -> void:
	_is_open = open_state
	if _door_tween and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = create_tween().set_parallel(true)
	var target_rad: float = deg_to_rad(DOOR_OPEN_ANGLE_DEG) if _is_open else 0.0
	if door_pivot:
		_door_tween.tween_property(door_pivot, "rotation:y", target_rad, DOOR_ANIM_DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if interior_light and not is_haunted:
		var target_energy: float = 0.85 if _is_open else 0.0
		_door_tween.tween_property(interior_light, "light_energy", target_energy, 0.18)
	if interactable:
		interactable.prompt_message = "Cerrar microondas" if _is_open else "Abrir microondas"
