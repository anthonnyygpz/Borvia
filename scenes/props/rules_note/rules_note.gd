class_name RulesNote
extends StaticBody3D

signal rules_note_interacted

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	if interactable:
		interactable.prompt_message = "Leer Reglas del Turno Nocturno"
		interactable.interaction_executed.connect(_on_interacted)


func _on_interacted(_player: Node3D) -> void:
	rules_note_interacted.emit()
	for node: Node in get_tree().get_nodes_in_group("horror_hud"):
		var hud: HorrorHUD = node as HorrorHUD
		if hud:
			hud.open_rules_modal()
			return
