class_name SettingsMenu
extends CanvasLayer

signal back_requested

enum Tab { VIDEO, AUDIO, CONTROLS }

var _current_tab: Tab = Tab.VIDEO
var _listening_action: String = ""
var _listening_button: Button = null

var background: ColorRect
var button_tab_video: Button
var button_tab_audio: Button
var button_tab_controls: Button

var panel_video: VBoxContainer
var panel_audio: VBoxContainer
var panel_controls: VBoxContainer

var option_button_resolution: OptionButton
var option_button_window_mode: OptionButton
var check_button_vsync: CheckButton

var slider_master: HSlider
var label_master_val: Label
var slider_music: HSlider
var label_music_val: Label
var slider_sfx: HSlider
var label_sfx_val: Label

var slider_sensitivity: HSlider
var label_sensitivity_val: Label
var check_button_invert_y: CheckButton
var v_box_keybindings: VBoxContainer

var button_defaults: Button
var button_apply: Button
var button_back: Button

var audio_player_hover: AudioStreamPlayer
var audio_player_click: AudioStreamPlayer

var _action_buttons: Dictionary = {}
var _nodes_initialized: bool = false


func _find_child_named(parent: Node, target_name: String) -> Node:
	if parent.name == target_name:
		return parent
	for child in parent.get_children():
		var found := _find_child_named(child, target_name)
		if found:
			return found
	return null


func _ensure_nodes() -> void:
	if _nodes_initialized:
		return
	_nodes_initialized = true

	background = _find_child_named(self, "Background") as ColorRect
	button_tab_video = _find_child_named(self, "ButtonTabVideo") as Button
	button_tab_audio = _find_child_named(self, "ButtonTabAudio") as Button
	button_tab_controls = _find_child_named(self, "ButtonTabControls") as Button

	panel_video = _find_child_named(self, "PanelVideo") as VBoxContainer
	panel_audio = _find_child_named(self, "PanelAudio") as VBoxContainer
	panel_controls = _find_child_named(self, "PanelControls") as VBoxContainer

	option_button_resolution = _find_child_named(self, "OptionButtonResolution") as OptionButton
	option_button_window_mode = _find_child_named(self, "OptionButtonWindowMode") as OptionButton
	check_button_vsync = _find_child_named(self, "CheckButtonVsync") as CheckButton

	slider_master = _find_child_named(self, "SliderMaster") as HSlider
	label_master_val = _find_child_named(self, "LabelMasterVal") as Label
	slider_music = _find_child_named(self, "SliderMusic") as HSlider
	label_music_val = _find_child_named(self, "LabelMusicVal") as Label
	slider_sfx = _find_child_named(self, "SliderSfx") as HSlider
	label_sfx_val = _find_child_named(self, "LabelSfxVal") as Label

	slider_sensitivity = _find_child_named(self, "SliderSensitivity") as HSlider
	label_sensitivity_val = _find_child_named(self, "LabelSensitivityVal") as Label
	check_button_invert_y = _find_child_named(self, "CheckButtonInvertY") as CheckButton
	v_box_keybindings = _find_child_named(self, "VBoxKeybindings") as VBoxContainer

	button_defaults = _find_child_named(self, "ButtonDefaults") as Button
	button_apply = _find_child_named(self, "ButtonApply") as Button
	button_back = _find_child_named(self, "ButtonBack") as Button

	audio_player_hover = _find_child_named(self, "AudioPlayerHover") as AudioStreamPlayer
	audio_player_click = _find_child_named(self, "AudioPlayerClick") as AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_ensure_nodes()
	GameSettings.ensure_initialized()
	_setup_options()
	_connect_signals()
	_build_keybindings_list()
	_load_values_from_settings()
	_switch_tab(Tab.VIDEO)


func _setup_options() -> void:
	option_button_resolution.clear()
	for i in range(GameSettings.RESOLUTION_NAMES.size()):
		option_button_resolution.add_item(GameSettings.RESOLUTION_NAMES[i], i)

	option_button_window_mode.clear()
	for i in range(GameSettings.WINDOW_MODE_NAMES.size()):
		option_button_window_mode.add_item(GameSettings.WINDOW_MODE_NAMES[i], i)


func _connect_signals() -> void:
	button_tab_video.pressed.connect(func() -> void: _switch_tab(Tab.VIDEO))
	button_tab_audio.pressed.connect(func() -> void: _switch_tab(Tab.AUDIO))
	button_tab_controls.pressed.connect(func() -> void: _switch_tab(Tab.CONTROLS))

	button_defaults.pressed.connect(_on_defaults_pressed)
	button_apply.pressed.connect(_on_apply_pressed)
	button_back.pressed.connect(_on_back_pressed)

	slider_master.value_changed.connect(_on_master_slider_changed)
	slider_music.value_changed.connect(_on_music_slider_changed)
	slider_sfx.value_changed.connect(_on_sfx_slider_changed)
	slider_sensitivity.value_changed.connect(_on_sensitivity_slider_changed)

	_connect_hover_and_click(self)


func _connect_hover_and_click(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			child.mouse_entered.connect(_play_hover_sound)
			child.focus_entered.connect(_play_hover_sound)
		_connect_hover_and_click(child)


func _build_keybindings_list() -> void:
	for child in v_box_keybindings.get_children():
		child.queue_free()
	_action_buttons.clear()

	var crimson_font = load("res://assets/fonts/CrimsonText-Regular.ttf")

	for item in GameSettings.CONFIGURABLE_ACTIONS:
		var act: String = item["action"]
		var lbl_text: String = item["label"]

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var label := Label.new()
		label.text = lbl_text
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if crimson_font:
			label.add_theme_font_override("font", crimson_font)
			label.add_theme_font_size_override("font_size", 22)
		label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.88, 1.0))
		row.add_child(label)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 36)
		btn.text = "[ " + GameSettings.get_action_key_name(act) + " ]"
		if crimson_font:
			btn.add_theme_font_override("font", crimson_font)
			btn.add_theme_font_size_override("font_size", 22)
		btn.mouse_entered.connect(_play_hover_sound)
		btn.focus_entered.connect(_play_hover_sound)
		btn.pressed.connect(func() -> void: _start_listening_key(act, btn))
		row.add_child(btn)

		_action_buttons[act] = btn
		v_box_keybindings.add_child(row)


func _start_listening_key(action_name: String, btn: Button) -> void:
	_play_click_sound()
	if _listening_button:
		_listening_button.text = "[ " + GameSettings.get_action_key_name(_listening_action) + " ]"

	_listening_action = action_name
	_listening_button = btn
	btn.text = "[ Presiona tecla... ]"


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if _listening_action != "":
		if event is InputEventKey and event.pressed:
			var keycode: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
			if keycode == KEY_ESCAPE:
				_cancel_listening_key()
			else:
				GameSettings.set_action_key(_listening_action, keycode)
				if _listening_button:
					_listening_button.text = "[ " + GameSettings.get_action_key_name(_listening_action) + " ]"
				_listening_action = ""
				_listening_button = null
				_play_click_sound()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func _cancel_listening_key() -> void:
	if _listening_button and _listening_action != "":
		_listening_button.text = "[ " + GameSettings.get_action_key_name(_listening_action) + " ]"
	_listening_action = ""
	_listening_button = null


func _switch_tab(tab: Tab) -> void:
	_cancel_listening_key()
	_current_tab = tab

	panel_video.visible = (tab == Tab.VIDEO)
	panel_audio.visible = (tab == Tab.AUDIO)
	panel_controls.visible = (tab == Tab.CONTROLS)

	var active_color := Color(0.95, 0.25, 0.25, 1.0)
	var inactive_color := Color(0.65, 0.65, 0.7, 1.0)

	button_tab_video.add_theme_color_override("font_color", active_color if tab == Tab.VIDEO else inactive_color)
	button_tab_audio.add_theme_color_override("font_color", active_color if tab == Tab.AUDIO else inactive_color)
	button_tab_controls.add_theme_color_override("font_color", active_color if tab == Tab.CONTROLS else inactive_color)


func _load_values_from_settings() -> void:
	option_button_resolution.selected = GameSettings.resolution_index
	option_button_window_mode.selected = GameSettings.window_mode_index
	check_button_vsync.button_pressed = GameSettings.vsync_enabled

	slider_master.value = GameSettings.master_volume * 100.0
	label_master_val.text = str(int(slider_master.value)) + "%"

	slider_music.value = GameSettings.music_volume * 100.0
	label_music_val.text = str(int(slider_music.value)) + "%"

	slider_sfx.value = GameSettings.sfx_volume * 100.0
	label_sfx_val.text = str(int(slider_sfx.value)) + "%"

	slider_sensitivity.value = (GameSettings.mouse_sensitivity / 0.002) * 100.0
	label_sensitivity_val.text = "%.1fx" % (slider_sensitivity.value / 100.0)

	check_button_invert_y.button_pressed = GameSettings.invert_y

	_update_keybinding_labels()


func _update_keybinding_labels() -> void:
	for act in _action_buttons.keys():
		var btn: Button = _action_buttons[act] as Button
		if btn:
			btn.text = "[ " + GameSettings.get_action_key_name(act) + " ]"


func _on_master_slider_changed(val: float) -> void:
	label_master_val.text = str(int(val)) + "%"
	GameSettings.set_bus_volume("Master", val / 100.0)


func _on_music_slider_changed(val: float) -> void:
	label_music_val.text = str(int(val)) + "%"
	GameSettings.set_bus_volume("Music", val / 100.0)


func _on_sfx_slider_changed(val: float) -> void:
	label_sfx_val.text = str(int(val)) + "%"
	GameSettings.set_bus_volume("SFX", val / 100.0)


func _on_sensitivity_slider_changed(val: float) -> void:
	label_sensitivity_val.text = "%.1fx" % (val / 100.0)
	GameSettings.mouse_sensitivity = (val / 100.0) * 0.002


func _on_apply_pressed() -> void:
	_play_click_sound()
	_cancel_listening_key()

	GameSettings.resolution_index = option_button_resolution.selected
	GameSettings.window_mode_index = option_button_window_mode.selected
	GameSettings.vsync_enabled = check_button_vsync.button_pressed

	GameSettings.master_volume = slider_master.value / 100.0
	GameSettings.music_volume = slider_music.value / 100.0
	GameSettings.sfx_volume = slider_sfx.value / 100.0

	GameSettings.mouse_sensitivity = (slider_sensitivity.value / 100.0) * 0.002
	GameSettings.invert_y = check_button_invert_y.button_pressed

	GameSettings.save_settings()
	GameSettings.apply_all()


func _on_defaults_pressed() -> void:
	_play_click_sound()
	_cancel_listening_key()
	GameSettings.reset_to_defaults()
	_load_values_from_settings()


func _on_back_pressed() -> void:
	_play_click_sound()
	_cancel_listening_key()
	_on_apply_pressed()
	close()


func open() -> void:
	_ensure_nodes()
	_load_values_from_settings()
	_switch_tab(Tab.VIDEO)
	visible = true


func close() -> void:
	visible = false
	back_requested.emit()


func _play_hover_sound() -> void:
	if visible and audio_player_hover:
		audio_player_hover.play()


func _play_click_sound() -> void:
	if audio_player_click:
		audio_player_click.play()
