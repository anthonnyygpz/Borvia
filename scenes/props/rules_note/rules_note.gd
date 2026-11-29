class_name RulesNote
extends StaticBody3D

signal rules_note_interacted

const FALL_DELAY: float = 0.35
const FALL_DURATION: float = 0.65
const DIALOGUE_AFTER_LAND_DELAY: float = 0.3

const DISCOVER_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "¿Y esta hoja? Estaba atorada arriba de la caja de luz...",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Está escrita a mano. Alguien la dejó aquí a propósito.",
	},
]

const AFTER_READ_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Qué onda con esto... seguro es broma del turno pasado, ¿no?",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Igual me la guardo, nomás por si las dudas.",
	},
]

@export var power_lever: PowerLever
@export var phone_dialogue: PhoneDialogue
@export var fall_offset: Vector3 = Vector3(0.32, -1.668, 0.06)
@export var fall_rotation_degrees: Vector3 = Vector3(0.0, 48.0, 0.0)
@export var drop_sound: AudioStream
@export var discover_voice_lines: Array[AudioStream] = []
@export var after_read_voice_lines: Array[AudioStream] = []

@onready var interactable: Interactable = $Interactable

var _has_fallen: bool = false
var _discovered: bool = false
var _read_once: bool = false
var _audio_drop: AudioStreamPlayer3D = null


func has_fallen() -> bool:
	return _has_fallen


func _ready() -> void:
	if interactable:
		interactable.show_world_prompt = false
		interactable.prompt_message = "Recoger nota del piso"
		interactable.interaction_executed.connect(_on_interacted)

	_audio_drop = AudioStreamPlayer3D.new()
	_audio_drop.name = "AudioNoteDrop"
	_audio_drop.stream = drop_sound
	_audio_drop.volume_db = 2.0
	_audio_drop.max_distance = 14.0
	_audio_drop.bus = &"SFX"
	add_child(_audio_drop)

	if power_lever:
		if not power_lever.power_restored.is_connected(_on_power_restored):
			power_lever.power_restored.connect(_on_power_restored)
		if not power_lever.is_power_on:
			_set_world_active(false)


func _set_world_active(active: bool) -> void:
	visible = active
	if interactable:
		interactable.action_enabled = active
		interactable.set_deferred("monitoring", active)
		interactable.set_deferred("monitorable", active)
	var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col:
		col.set_deferred("disabled", not active)


func _on_power_restored(_player: Node3D) -> void:
	if _has_fallen:
		return
	_has_fallen = true
	get_tree().create_timer(FALL_DELAY).timeout.connect(_start_fall)


func _start_fall() -> void:
	if not is_instance_valid(self):
		return
	_set_world_active(true)
	_play_drop_sound()

	var target_pos: Vector3 = position + fall_offset
	var target_rot: Vector3 = rotation_degrees + fall_rotation_degrees
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position", target_pos, FALL_DURATION).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "rotation_degrees", target_rot, FALL_DURATION * 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_interval(DIALOGUE_AFTER_LAND_DELAY)
	tween.chain().tween_callback(_trigger_discover_dialogue)


func _trigger_discover_dialogue() -> void:
	if _discovered:
		return
	_discovered = true
	_play_lines(DISCOVER_LINES, discover_voice_lines)


func _play_drop_sound() -> void:
	if _audio_drop and _audio_drop.stream:
		_audio_drop.pitch_scale = randf_range(0.95, 1.03)
		_audio_drop.play()


func _on_interacted(player: Node3D) -> void:
	_discovered = true
	rules_note_interacted.emit()
	if player and player.has_method("pickup_rules_note"):
		player.call("pickup_rules_note")
		if not _read_once and player.has_signal("rules_note_lowered"):
			_read_once = true
			if not player.is_connected("rules_note_lowered", _on_rules_closed):
				player.connect("rules_note_lowered", _on_rules_closed, CONNECT_ONE_SHOT)
		_set_world_active(false)
		return
	for node: Node in get_tree().get_nodes_in_group("horror_hud"):
		var hud: HorrorHUD = node as HorrorHUD
		if hud:
			hud.open_rules_modal()
			if not _read_once:
				_read_once = true
				if not hud.is_connected("rules_closed", _on_rules_closed) and hud.has_signal("rules_closed"):
					hud.connect("rules_closed", _on_rules_closed, CONNECT_ONE_SHOT)
			return


func _on_rules_closed() -> void:
	_play_lines(AFTER_READ_LINES, after_read_voice_lines)


func _play_lines(lines: Array[Dictionary], clips: Array[AudioStream]) -> void:
	if phone_dialogue:
		phone_dialogue.play_monologue(lines, clips)
