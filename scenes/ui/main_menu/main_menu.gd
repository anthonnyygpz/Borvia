extends Control

@onready var sfx_navigation = $SfxNavigation
@onready var sfx_click = $SfxClick
@onready var btn_container = $MarginContainer/VBoxContainer


func _ready() -> void:
	for button in btn_container.get_children():
		if button is Button:
			button.focus_entered.connect(_play_navigation)
			button.mouse_entered.connect(_play_navigation)

			button.pressed.connect(_play_click)

	for node in btn_container.get_children():
		if node is Button:
			node.grab_focus()
			break


func _play_navigation() -> void:
	sfx_navigation.play()


func _play_click() -> void:
	sfx_click.play()


func _process(_delta: float) -> void:
	pass


func _on_btn_play_pressed() -> void:
	# await sfx_click.finished()
	# get_tree().change_scene("res://scenes/levels/level_1/Level1.tscn")
	print('Cambio de escena')
	pass


func _on_btn_exit_pressed() -> void:
	get_tree().quit()
