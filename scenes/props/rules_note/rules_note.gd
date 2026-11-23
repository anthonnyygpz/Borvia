class_name RulesNote
extends StaticBody3D

signal rules_note_interacted

const FALL_DURATION: float = 0.55
const DISCOVER_DISTANCE: float = 2.4

const DISCOVER_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "¿Y esto? Esta tabla no estaba en el piso cuando llegué...",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Parece una nota escrita a mano... alguien la dejó para el que cubriera el turno.",
	},
]

const AFTER_READ_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Esto tiene que ser una broma del turno anterior... ¿verdad?",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Mejor la tengo a la mano. Nomás por si acaso.",
	},
]

@export var power_lever: PowerLever
@export var phone_dialogue: PhoneDialogue
@export var fall_offset: Vector3 = Vector3(-0.22, -1.154, -0.32)
@export var fall_rotation_degrees: Vector3 = Vector3(0.0, 48.0, 0.0)
@export var drop_sound: AudioStream
@export var discover_voice_lines: Array[AudioStream] = []
@export var after_read_voice_lines: Array[AudioStream] = []

@onready var interactable: Interactable = $Interactable

var _has_fallen: bool = false
var _discovered: bool = false
var _read_once: bool = false
var _audio_drop: AudioStreamPlayer3D = null


func _ready() -> void:
	if interactable:
		interactable.show_world_prompt = false
		interactable.prompt_message = "Leer nota doblada"
		interactable.interaction_executed.connect(_on_interacted)
	_audio_drop = AudioStreamPlayer3D.new()
	_audio_drop.name = "AudioNoteDrop"
	_audio_drop.stream = drop_sound
	_audio_drop.max_distance = 12.0
	_audio_drop.bus = &"SFX"
	add_child(_audio_drop)
	if power_lever and not power_lever.power_restored.is_connected(_on_power_restored):
		power_lever.power_restored.connect(_on_power_restored)


func _process(_delta: float) -> void:
	if not _has_fallen or _discovered:
		return
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player and player.global_position.distance_to(global_position) <= DISCOVER_DISTANCE:
		_discovered = true
		_play_lines(DISCOVER_LINES, discover_voice_lines)


func _on_power_restored(_player: Node3D) -> void:
	if _has_fallen:
		return
	_has_fallen = true
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if not is_instance_valid(self):
			return
		var target_pos: Vector3 = position + fall_offset
		var target_rot: Vector3 = rotation_degrees + fall_rotation_degrees
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(self, "position", target_pos, FALL_DURATION).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "rotation_degrees", target_rot, FALL_DURATION * 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.chain().tween_callback(_play_drop_sound)
	)


func _play_drop_sound() -> void:
	if _audio_drop and _audio_drop.stream:
		_audio_drop.pitch_scale = randf_range(0.9, 1.0)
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
		visible = false
		if interactable:
			interactable.action_enabled = false
			interactable.set_deferred("monitoring", false)
			interactable.set_deferred("monitorable", false)
		var col: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col:
			col.set_deferred("disabled", true)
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
