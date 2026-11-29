class_name LoreNote
extends StaticBody3D

@export var prompt_text: String = "Leer nota arrugada"
@export var speaker_name: String = "NOTA DEL TURNO ANTERIOR"
@export_multiline var note_lines: Array[String] = []
@export var voice_lines: Array[AudioStream] = []
@export var phone_dialogue: PhoneDialogue

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	if interactable:
		interactable.show_world_prompt = false
		interactable.prompt_message = prompt_text
		interactable.interaction_executed.connect(_on_interacted)


func _on_interacted(_player: Node3D) -> void:
	if note_lines.is_empty():
		return
	var target_dialogue: PhoneDialogue = phone_dialogue
	if target_dialogue == null and get_tree().current_scene:
		target_dialogue = get_tree().current_scene.get_node_or_null("PhoneDialogue") as PhoneDialogue
	if target_dialogue == null:
		return

	var entries: Array[Dictionary] = []
	for line: String in note_lines:
		entries.append({
			"speaker": speaker_name,
			"is_manager": false,
			"text": line,
		})
	target_dialogue.play_monologue(entries, voice_lines)
