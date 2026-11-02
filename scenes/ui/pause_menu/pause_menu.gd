class_name PauseMenu
extends CanvasLayer

@onready var background: ColorRect = $Background
@onready var margin_container: MarginContainer = $MarginContainer
@onready var vbox_buttons: VBoxContainer = $MarginContainer/VBoxContainerMenu/VBoxButtons
@onready var button_resume: Button = $MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonResume
@onready var button_settings: Button = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonSettings")
@onready var button_restart: Button = $MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonRestart
@onready var button_main_menu: Button = $MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonMainMenu
@onready var button_exit: Button = $MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonExit
@onready var settings_menu: SettingsMenu = get_node_or_null("SettingsMenu")
@onready var audio_player_hover: AudioStreamPlayer = $AudioPlayerHover
@onready var audio_player_click: AudioStreamPlayer = $AudioPlayerClick

const TARGET_SPLIT_POSITION: float = 0.42
const ANIMATION_DURATION: float = 0.22

var is_paused: bool = false
var _active_tween: Tween = null
var _material: ShaderMaterial = null
var _signals_connected: bool = false


func _ensure_nodes() -> void:
	if not background:
		background = get_node_or_null("Background") as ColorRect
	if not margin_container:
		margin_container = get_node_or_null("MarginContainer") as MarginContainer
	if not vbox_buttons:
		vbox_buttons = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons") as VBoxContainer
	if not button_resume:
		button_resume = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonResume") as Button
	if not button_settings:
		button_settings = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonSettings") as Button
	if not button_restart:
		button_restart = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonRestart") as Button
	if not button_main_menu:
		button_main_menu = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonMainMenu") as Button
	if not button_exit:
		button_exit = get_node_or_null("MarginContainer/VBoxContainerMenu/VBoxButtons/ButtonExit") as Button
	if not settings_menu:
		settings_menu = get_node_or_null("SettingsMenu") as SettingsMenu
	if not audio_player_hover:
		audio_player_hover = get_node_or_null("AudioPlayerHover") as AudioStreamPlayer
	if not audio_player_click:
		audio_player_click = get_node_or_null("AudioPlayerClick") as AudioStreamPlayer

	_connect_button_signals()


func _get_shader_material() -> ShaderMaterial:
	_ensure_nodes()
	if _material:
		return _material
	if background and background.material is ShaderMaterial:
		_material = background.material as ShaderMaterial
	return _material


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_ensure_nodes()
	
	var mat := _get_shader_material()
	if mat:
		mat.set_shader_parameter("split_position", 0.0)


func _connect_button_signals() -> void:
	if _signals_connected or not button_resume:
		return
	_signals_connected = true

	button_resume.pressed.connect(_on_button_resume_pressed)
	if button_settings:
		button_settings.pressed.connect(_on_button_settings_pressed)
	button_restart.pressed.connect(_on_button_restart_pressed)
	button_main_menu.pressed.connect(_on_button_main_menu_pressed)
	button_exit.pressed.connect(_on_button_exit_pressed)

	if settings_menu and not settings_menu.back_requested.is_connected(_on_settings_back):
		settings_menu.back_requested.connect(_on_settings_back)

	if vbox_buttons:
		for child in vbox_buttons.get_children():
			if child is Button:
				child.mouse_entered.connect(_play_hover_sound)
				child.focus_entered.connect(_play_hover_sound)


func _input(event: InputEvent) -> void:
	if settings_menu and settings_menu.visible:
		return

	if is_paused and event.is_action_pressed("ui_cancel"):
		resume_game()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_paused and event.is_action_pressed("ui_cancel"):
		pause_game()
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func toggle_pause() -> void:
	if is_paused:
		resume_game()
	else:
		pause_game()


func pause_game() -> void:
	if is_paused:
		return

	_ensure_nodes()
	is_paused = true
	if is_inside_tree():
		get_tree().paused = true
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	if margin_container:
		margin_container.modulate.a = 0.0

	var mat := _get_shader_material()
	_active_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_active_tween.set_parallel(true)
	if mat:
		_active_tween.tween_property(
			mat,
			"shader_parameter/split_position",
			TARGET_SPLIT_POSITION,
			ANIMATION_DURATION
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if margin_container:
		_active_tween.tween_property(
			margin_container,
			"modulate:a",
			1.0,
			ANIMATION_DURATION
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if button_resume and button_resume.is_inside_tree():
		button_resume.grab_focus()


func resume_game() -> void:
	if not is_paused:
		return

	_ensure_nodes()
	is_paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	var mat := _get_shader_material()
	_active_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_active_tween.set_parallel(true)
	if mat:
		_active_tween.tween_property(
			mat,
			"shader_parameter/split_position",
			0.0,
			ANIMATION_DURATION * 0.8
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	if margin_container:
		_active_tween.tween_property(
			margin_container,
			"modulate:a",
			0.0,
			ANIMATION_DURATION * 0.8
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	_active_tween.chain().tween_callback(_on_resume_animation_completed)


func _on_resume_animation_completed() -> void:
	visible = false
	if is_inside_tree():
		get_tree().paused = false


func _on_button_resume_pressed() -> void:
	_play_click_sound()
	resume_game()


func _on_button_settings_pressed() -> void:
	_play_click_sound()
	if settings_menu:
		settings_menu.open()


func _on_settings_back() -> void:
	if button_settings:
		button_settings.grab_focus()


func _on_button_restart_pressed() -> void:
	_play_click_sound()
	is_paused = false
	if is_inside_tree():
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		get_tree().reload_current_scene()


func _on_button_main_menu_pressed() -> void:
	_play_click_sound()
	is_paused = false
	if is_inside_tree():
		get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("exit_store"):
		audio_mgr.call("exit_store", 0.4)
	var scene_mgr: Node = get_node_or_null("/root/SceneManager")
	if scene_mgr and scene_mgr.has_method("transition_to_scene"):
		scene_mgr.call("transition_to_scene", "res://scenes/ui/main_menu/main_menu.tscn")
	elif is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/ui/main_menu/main_menu.tscn")


func _on_button_exit_pressed() -> void:
	_play_click_sound()
	get_tree().quit()


func _play_hover_sound() -> void:
	if visible and audio_player_hover:
		audio_player_hover.play()


func _play_click_sound() -> void:
	if audio_player_click:
		audio_player_click.play()
