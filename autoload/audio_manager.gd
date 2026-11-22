extends Node

const AMBIENT_VOLUME_DB: float = -10.0
const ENTRANCE_DOOR_VOLUME_DB: float = -6.0
const SILENT_VOLUME_DB: float = -80.0
const DEFAULT_FADE_TIME: float = 2.0

var ambient_player: AudioStreamPlayer
var entrance_door_player: AudioStreamPlayer
var stream_intro: AudioStream
var stream_loop: AudioStream
var stream_entrance_door: AudioStream


func _ready() -> void:
	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientStorePlayer"

	stream_intro = load("res://assets/audio/ambient_store_intro.ogg")
	stream_loop = load("res://assets/audio/ambient_store_loop.ogg")
	stream_entrance_door = load("res://assets/audio/store_entrance_door.wav")

	if stream_intro is AudioStreamOggVorbis:
		(stream_intro as AudioStreamOggVorbis).loop = false
	if stream_loop is AudioStreamOggVorbis:
		(stream_loop as AudioStreamOggVorbis).loop = true

	ambient_player.volume_db = AMBIENT_VOLUME_DB
	ambient_player.bus = &"Music"
	ambient_player.finished.connect(_on_ambient_finished)
	add_child(ambient_player)

	entrance_door_player = AudioStreamPlayer.new()
	entrance_door_player.name = "StoreEntranceDoorPlayer"
	entrance_door_player.stream = stream_entrance_door
	entrance_door_player.volume_db = ENTRANCE_DOOR_VOLUME_DB
	entrance_door_player.bus = &"SFX"
	add_child(entrance_door_player)


func _on_ambient_finished() -> void:
	if ambient_player.stream == stream_intro and stream_loop != null:
		ambient_player.stream = stream_loop
		ambient_player.play()


func exit_store(fade_time: float = DEFAULT_FADE_TIME) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(ambient_player, "volume_db", SILENT_VOLUME_DB, fade_time)
	tween.tween_callback(ambient_player.stop)
	tween.tween_callback(func() -> void: ambient_player.volume_db = AMBIENT_VOLUME_DB)


func enter_store() -> void:
	if not ambient_player.playing and stream_intro != null:
		ambient_player.stream = stream_intro
		ambient_player.volume_db = AMBIENT_VOLUME_DB
		ambient_player.play()


func play_store_entrance_door() -> void:
	if entrance_door_player != null and entrance_door_player.stream != null:
		entrance_door_player.play()
