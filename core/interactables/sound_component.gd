@tool
class_name SoundComponent
extends InteractionComponent

@export var sound: AudioStream
@export var sound_return: AudioStream
@export var toggle: bool = false
@export var volume_db: float = 0.0
@export var pitch_scale: float = 1.0
@export var pitch_variation: float = 0.0
@export var target_node: NodePath
@export var play_while_visible: NodePath

var _returned: bool = false


func execute(_target: Node, _player: Node3D) -> void:
	if not _can_play():
		return
	var stream := sound_return if toggle and _returned and sound_return else sound
	if stream == null:
		return

	var target := resolve_node(target_node, _target)
	if target == null:
		return
	if toggle:
		_returned = not _returned

	var playback := AudioStreamPlayer3D.new()
	target.add_child(playback)
	playback.stream = stream
	playback.volume_db = volume_db
	playback.pitch_scale = pitch_scale + randf_range(-pitch_variation, pitch_variation)
	playback.finished.connect(playback.queue_free)
	playback.play()


func _can_play() -> bool:
	var gate := _gate()
	if gate == null:
		return true
	return gate.visible and not gate.get_meta(&"dispenser_empty", false)


func _gate() -> Node3D:
	if play_while_visible.is_empty():
		return null
	return get_node_or_null(play_while_visible) as Node3D
