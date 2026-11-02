extends Node

var ambient_player: AudioStreamPlayer
var stream_intro: AudioStream
var stream_loop: AudioStream

func _ready() -> void:
	ambient_player = AudioStreamPlayer.new()
	
	stream_intro = load("res://assets/audio/enviroment/ambient-sounds.ogg")
	stream_loop = load("res://assets/audio/enviroment/ambient-sounds_long.ogg")
	
	# Asegurar que el intro no tenga bucle y el principal sí
	if stream_intro is AudioStreamOggVorbis:
		stream_intro.loop = false
	if stream_loop is AudioStreamOggVorbis:
		stream_loop.loop = true
	
	ambient_player.volume_db = -10.0
	ambient_player.bus = "Music"
	ambient_player.finished.connect(_on_ambient_finished)
	add_child(ambient_player)


func _on_ambient_finished() -> void:
	# Si acaba de terminar el intro, cambiamos al audio en bucle
	if ambient_player.stream == stream_intro:
		ambient_player.stream = stream_loop
		ambient_player.play()


# Función para detener la música suavemente cuando salgamos del Oxxo
func exit_store(fade_time: float = 2.0) -> void:
	var tween = create_tween()
	tween.tween_property(ambient_player, "volume_db", -80.0, fade_time)
	tween.tween_callback(ambient_player.stop)
	# Restauramos el volumen por si volvemos a entrar
	tween.tween_callback(func(): ambient_player.volume_db = -10.0)


# Función para reactivar la música si volvemos a entrar a la tienda o iniciamos partida
func enter_store() -> void:
	if not ambient_player.playing:
		ambient_player.stream = stream_intro # Siempre empezamos con el intro
		ambient_player.volume_db = -10.0
		ambient_player.play()
