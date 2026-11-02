extends Control

@onready var sfx_navigation: AudioStreamPlayer = $SfxNavigation
@onready var sfx_click: AudioStreamPlayer = $SfxClick
@onready var btn_container: VBoxContainer = $MarginContainer/VBoxContainer
@onready var btn_settings: Button = get_node_or_null("MarginContainer/VBoxContainer/BtnSettings")
@onready var settings_menu: SettingsMenu = get_node_or_null("SettingsMenu")


func _ready() -> void:
	GameSettings.ensure_initialized()

	for button in btn_container.get_children():
		if button is Button:
			button.focus_entered.connect(_play_navigation)
			button.mouse_entered.connect(_play_navigation)
			button.pressed.connect(_play_click)

	if btn_settings:
		btn_settings.pressed.connect(_on_btn_settings_pressed)

	if settings_menu:
		settings_menu.back_requested.connect(_on_settings_back)

	for node in btn_container.get_children():
		if node is Button:
			node.grab_focus()
			break


func _play_navigation() -> void:
	sfx_navigation.play()


func _play_click() -> void:
	sfx_click.play()


func _on_btn_settings_pressed() -> void:
	if settings_menu:
		settings_menu.open()


func _on_settings_back() -> void:
	if btn_settings:
		btn_settings.grab_focus()


func _on_btn_play_pressed() -> void:
	# Iniciamos el bucle de sonido ambiente del Oxxo
	AudioManager.enter_store()
	
	# La animación del iris cambiará la escena al terminar su primer ciclo.
	SceneManager.transition_to_scene("res://scenes/levels/oxxo_level/oxxo_level.tscn")


func _on_btn_exit_pressed() -> void:
	get_tree().quit()
