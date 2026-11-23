class_name PauseMenu
extends CanvasLayer

const TARGET_SPLIT_POSITION: float = 0.42
const ANIMATION_DURATION: float = 0.22

var is_paused: bool = false
var _active_tween: Tween = null
var _material: ShaderMaterial = null

@onready var background: ColorRect = $Background
@onready var margin_container: MarginContainer = $MarginContainer
@onready var vbox_buttons: VBoxContainer = $MarginContainer/VBoxRoot/VBoxContainerMenu/VBoxButtons
@onready var button_resume: Button = $MarginContainer/VBoxRoot/VBoxContainerMenu/VBoxButtons/ButtonResume
@onready var button_settings: Button = get_node_or_null("MarginContainer/VBoxRoot/VBoxContainerMenu/VBoxButtons/ButtonSettings")
@onready var button_restart: Button = $MarginContainer/VBoxRoot/VBoxContainerMenu/VBoxButtons/ButtonRestart
@onready var button_main_menu: Button = $MarginContainer/VBoxRoot/VBoxContainerMenu/VBoxButtons/ButtonMainMenu
@onready var button_exit: Button = $MarginContainer/VBoxRoot/VBoxContainerMenu/VBoxButtons/ButtonExit
@onready var label_hint: Label = get_node_or_null("MarginContainer/VBoxRoot/LabelHint")
@onready var settings_menu: SettingsMenu = get_node_or_null("SettingsMenu")
@onready var audio_player_hover: AudioStreamPlayer = $AudioPlayerHover
@onready var audio_player_click: AudioStreamPlayer = $AudioPlayerClick


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if background and background.material is ShaderMaterial:
		_material = background.material as ShaderMaterial
		_material.set_shader_parameter("split_position", 0.0)

	_apply_horror_button_styles()
	UISoundHelper.bind_buttons(vbox_buttons, audio_player_hover, audio_player_click)

	button_resume.pressed.connect(resume_game)
	if button_settings:
		button_settings.pressed.connect(_on_button_settings_pressed)
	button_restart.pressed.connect(_on_button_restart_pressed)
	button_main_menu.pressed.connect(_on_button_main_menu_pressed)
	button_exit.pressed.connect(_on_button_exit_pressed)

	if settings_menu:
		settings_menu.back_requested.connect(_on_settings_back)


func _apply_horror_button_styles() -> void:
	if margin_container:
		margin_container.theme = HorrorUITheme.get_theme()
	var sb_normal: StyleBoxFlat = HorrorUITheme.create_menu_button_style(false)
	var sb_hover: StyleBoxFlat = HorrorUITheme.create_menu_button_style(true)
	var sb_pressed: StyleBoxFlat = HorrorUITheme.create_menu_button_style(false, true)
	for child: Node in vbox_buttons.get_children():
		if child is Button:
			var btn: Button = child as Button
			btn.add_theme_stylebox_override("normal", sb_normal)
			btn.add_theme_stylebox_override("hover", sb_hover)
			btn.add_theme_stylebox_override("focus", sb_hover)
			btn.add_theme_stylebox_override("pressed", sb_pressed)


func _is_pause_open_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			return true
	if event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.pressed and jb.button_index == JOY_BUTTON_START:
			return true
	return false


func _is_pause_close_event(event: InputEvent) -> bool:
	return _is_pause_open_event(event) or event.is_action_pressed("ui_cancel")


func _input(event: InputEvent) -> void:
	if GameSettings.update_input_device(event):
		_update_pause_hint()
	if settings_menu and settings_menu.visible:
		return

	if is_paused and _is_pause_close_event(event):
		resume_game()
		var vp: Viewport = get_viewport()
		if vp:
			vp.set_input_as_handled()
		return

	if is_paused and get_viewport().gui_get_focus_owner() == null:
		if (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed) or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
			if button_resume and button_resume.is_inside_tree():
				button_resume.grab_focus()


func _update_pause_hint() -> void:
	if label_hint == null:
		return
	if GameSettings.is_using_gamepad:
		var start_icon: String = GameSettings.get_gamepad_button_label(JOY_BUTTON_START)
		var back_icon: String = GameSettings.get_gamepad_button_label(JOY_BUTTON_B)
		label_hint.text = "[%s / %s] Reanudar turno" % [start_icon, back_icon]
	else:
		label_hint.text = "[ESC] Reanudar turno"


func _unhandled_input(event: InputEvent) -> void:
	if not is_paused and _is_pause_open_event(event):
		pause_game()
		var vp: Viewport = get_viewport()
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

	is_paused = true
	if is_inside_tree():
		get_tree().paused = true
	visible = true
	_update_pause_hint()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	if margin_container:
		margin_container.modulate.a = 0.0

	_active_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_active_tween.set_parallel(true)
	if _material:
		_active_tween.tween_property(
			_material,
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

	is_paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	_active_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_active_tween.set_parallel(true)
	if _material:
		_active_tween.tween_property(
			_material,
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


func _on_button_settings_pressed() -> void:
	if settings_menu:
		settings_menu.open()


func _on_settings_back() -> void:
	if button_settings:
		button_settings.grab_focus()


func _on_button_restart_pressed() -> void:
	is_paused = false
	if is_inside_tree():
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		get_tree().reload_current_scene()


func _on_button_main_menu_pressed() -> void:
	is_paused = false
	if is_inside_tree():
		get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.exit_store(0.4)
	SceneManager.transition_to_scene("res://scenes/ui/main_menu/main_menu.tscn")


func _on_button_exit_pressed() -> void:
	get_tree().quit()
