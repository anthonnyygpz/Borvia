class_name SettingsMenu
extends CanvasLayer

signal back_requested

enum Tab { VIDEO, AUDIO, CONTROLS }

@export var keybinding_row_scene: PackedScene

@onready var background: ColorRect = $Background
@onready var button_tab_video: Button = %ButtonTabVideo
@onready var button_tab_audio: Button = %ButtonTabAudio
@onready var button_tab_controls: Button = %ButtonTabControls
@onready var panel_video: VBoxContainer = %PanelVideo
@onready var panel_audio: VBoxContainer = %PanelAudio
@onready var panel_controls: VBoxContainer = %PanelControls
@onready var option_button_resolution: OptionButton = %OptionButtonResolution
@onready var option_button_window_mode: OptionButton = %OptionButtonWindowMode
@onready var check_button_vsync: CheckButton = %CheckButtonVsync
@onready var slider_master: HSlider = %SliderMaster
@onready var label_master_val: Label = %LabelMasterVal
@onready var slider_music: HSlider = %SliderMusic
@onready var label_music_val: Label = %LabelMusicVal
@onready var slider_sfx: HSlider = %SliderSfx
@onready var label_sfx_val: Label = %LabelSfxVal
@onready var slider_sensitivity: HSlider = %SliderSensitivity
@onready var label_sensitivity_val: Label = %LabelSensitivityVal
@onready var check_button_invert_y: CheckButton = %CheckButtonInvertY
@onready var v_box_keybindings: VBoxContainer = %VBoxKeybindings
@onready var button_defaults: Button = %ButtonDefaults
@onready var button_apply: Button = %ButtonApply
@onready var button_back: Button = %ButtonBack
@onready var audio_player_hover: AudioStreamPlayer = $AudioPlayerHover
@onready var audio_player_click: AudioStreamPlayer = $AudioPlayerClick

var _current_tab: Tab = Tab.VIDEO
var _listening_action: String = ""
var _listening_button: Button = null
var _action_rows: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	GameSettings.ensure_initialized()
	_setup_options()
	_connect_signals()
	_build_keybindings_list()
	UISoundHelper.bind_buttons(self, audio_player_hover, null)
	_load_values_from_settings()
	_switch_tab(Tab.VIDEO)


func _setup_options() -> void:
	option_button_resolution.clear()
	for i: int in range(GameSettings.RESOLUTION_NAMES.size()):
		option_button_resolution.add_item(GameSettings.RESOLUTION_NAMES[i], i)

	option_button_window_mode.clear()
	for i: int in range(GameSettings.WINDOW_MODE_NAMES.size()):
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


func _build_keybindings_list() -> void:
	if not v_box_keybindings or not keybinding_row_scene:
		return
	for child: Node in v_box_keybindings.get_children():
		child.queue_free()
	_action_rows.clear()

	for item: Dictionary in GameSettings.CONFIGURABLE_ACTIONS:
		var act: String = String(item["action"])
		var lbl_text: String = String(item["label"])
		var row: KeybindingRow = keybinding_row_scene.instantiate() as KeybindingRow
		if row:
			v_box_keybindings.add_child(row)
			row.setup(act, lbl_text, GameSettings.get_action_key_name(act))
			row.rebind_requested.connect(_start_listening_key)
			_action_rows[act] = row


func _start_listening_key(action_name: String, btn: Button) -> void:
	_play_click_sound()
	if _listening_button and _listening_action != "":
		_listening_button.text = "[ " + GameSettings.get_action_key_name(_listening_action) + " ]"

	_listening_action = action_name
	_listening_button = btn
	btn.text = "[ Presiona tecla... ]"


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if _listening_action != "":
		if event is InputEventKey and event.pressed:
			var key_ev: InputEventKey = event as InputEventKey
			var keycode: Key = key_ev.physical_keycode if key_ev.physical_keycode != KEY_NONE else key_ev.keycode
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

	var active_color: Color = Color(0.95, 0.25, 0.25, 1.0)
	var inactive_color: Color = Color(0.65, 0.65, 0.7, 1.0)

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
	for act: String in _action_rows.keys():
		var row: KeybindingRow = _action_rows[act] as KeybindingRow
		if row:
			row.update_key_text(GameSettings.get_action_key_name(act))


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
	_load_values_from_settings()
	_switch_tab(Tab.VIDEO)
	visible = true


func close() -> void:
	visible = false
	back_requested.emit()


func _play_click_sound() -> void:
	if audio_player_click:
		audio_player_click.play()
