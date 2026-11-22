extends Control

const STORE_ENTRANCE_REVEAL_DURATION: float = 3.5

@onready var sfx_navigation: AudioStreamPlayer = $SfxNavigation
@onready var sfx_click: AudioStreamPlayer = $SfxClick
@onready var btn_container: VBoxContainer = $MarginContainer/VBoxContainer
@onready var btn_settings: Button = get_node_or_null("MarginContainer/VBoxContainer/BtnSettings")
@onready var settings_menu: SettingsMenu = get_node_or_null("SettingsMenu")


func _ready() -> void:
	GameSettings.ensure_initialized()

	UISoundHelper.bind_buttons(btn_container, sfx_navigation, sfx_click)

	if btn_settings:
		btn_settings.pressed.connect(_on_btn_settings_pressed)

	if settings_menu:
		settings_menu.back_requested.connect(_on_settings_back)

	for node: Node in btn_container.get_children():
		if node is Button:
			(node as Button).grab_focus()
			break


func _on_btn_settings_pressed() -> void:
	if settings_menu:
		settings_menu.open()


func _on_settings_back() -> void:
	if btn_settings:
		btn_settings.grab_focus()


func _on_btn_play_pressed() -> void:
	AudioManager.enter_store()
	SceneManager.transition_to_scene(
		"res://scenes/levels/oxxo_level/oxxo_level.tscn",
		AudioManager.play_store_entrance_door,
		STORE_ENTRANCE_REVEAL_DURATION
	)


func _on_btn_exit_pressed() -> void:
	get_tree().quit()
