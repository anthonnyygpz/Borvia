class_name SoundComponent
extends InteractionComponent

@export var sound: AudioStream
@export var volume_db: float = 0.0
@export var pitch_scale: float = 1.0
@export var pitch_variation: float = 0.0
@export var target_node: NodePath

func execute(_target: Node, _player: Node3D) -> void:
	if not sound:
		return

	var target: Node
	if target_node:
		target = get_node(target_node)
	else:
		target = _target

	if not target:
		return

	var player = AudioStreamPlayer3D.new()
	target.add_child(player)

	player.stream = sound
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale + randf_range(-pitch_variation, pitch_variation)
	player.play()

	player.finished.connect(func(): player.queue_free())
