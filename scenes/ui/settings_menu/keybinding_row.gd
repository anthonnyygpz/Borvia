class_name KeybindingRow
extends HBoxContainer

signal rebind_requested(action_name: String, button: Button)

@onready var label_action: Label = $LabelAction
@onready var button_key: Button = $ButtonKey

var action_id: String = ""


func setup(p_action_id: String, label_text: String, key_text: String) -> void:
	action_id = p_action_id
	if label_action:
		label_action.text = label_text
	update_key_text(key_text)
	if button_key and not button_key.pressed.is_connected(_on_button_pressed):
		button_key.pressed.connect(_on_button_pressed)


func update_key_text(key_text: String) -> void:
	if button_key:
		button_key.text = "[ " + key_text + " ]"


func _on_button_pressed() -> void:
	rebind_requested.emit(action_id, button_key)
