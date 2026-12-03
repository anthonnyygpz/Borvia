class_name StorageDoorSlamEvent
extends Node

const CORRIDOR_MIN_LOCAL_X: float = -5.95
const CORRIDOR_MAX_LOCAL_X: float = 0.35
const CORRIDOR_MIN_LOCAL_Z: float = -5.75
const CORRIDOR_MAX_LOCAL_Z: float = -4.05
const MONOLOGUE_DELAY_SECONDS: float = 0.6

const SELF_TALK_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "¿Qué... qué fue eso? ¿Por qué se cerró la puerta sola?",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Tranquilo... seguro fue una corriente de aire. El local es viejo, nada más fue el viento.",
	},
]

@export var power_lever: PowerLever
@export var storage_door: InteriorDoor
@export var architecture_root: Node3D
@export var phone_dialogue: PhoneDialogue
@export var monologue_voice_lines: Array[AudioStream] = []

var _armed: bool = false
var _triggered: bool = false


func _ready() -> void:
	if power_lever and not power_lever.power_restored.is_connected(_on_power_restored):
		power_lever.power_restored.connect(_on_power_restored)


func _on_power_restored(_player: Node3D) -> void:
	if not _triggered:
		_armed = true


func is_pending_slam() -> bool:
	return not _triggered


func suppress_for_climax() -> void:
	_armed = false
	_triggered = true


func _process(_delta: float) -> void:
	if not _armed or _triggered:
		return

	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return

	if _is_in_storage_corridor(player):
		if storage_door == null or not storage_door.is_open:
			return
		_trigger_slam()


func _is_in_storage_corridor(player: Node3D) -> bool:
	var local: Vector3 = (
		architecture_root.to_local(player.global_position)
		if architecture_root != null
		else player.global_position
	)
	return (
		local.x >= CORRIDOR_MIN_LOCAL_X
		and local.x <= CORRIDOR_MAX_LOCAL_X
		and local.z >= CORRIDOR_MIN_LOCAL_Z
		and local.z <= CORRIDOR_MAX_LOCAL_Z
	)


func _trigger_slam() -> void:
	_armed = false
	_triggered = true

	if storage_door:
		storage_door.slam_shut()

	if phone_dialogue:
		get_tree().create_timer(MONOLOGUE_DELAY_SECONDS).timeout.connect(func() -> void:
			if is_instance_valid(phone_dialogue):
				phone_dialogue.play_monologue(SELF_TALK_LINES, monologue_voice_lines)
		)
