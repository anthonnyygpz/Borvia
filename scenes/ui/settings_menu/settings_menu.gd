class_name SettingsMenu
extends CanvasLayer

signal back_requested

enum Tab { VIDEO, GRAPHICS, AUDIO, CONTROLS }

@export var keybinding_row_scene: PackedScene

@onready var background: ColorRect = $Background
@onready var panel_main: PanelContainer = $CenterContainer/PanelMain
@onready var scroll_container: ScrollContainer = $CenterContainer/PanelMain/MarginContainer/VBoxMain/ScrollContainer
@onready var button_tab_video: Button = %ButtonTabVideo
@onready var button_tab_graphics: Button = %ButtonTabGraphics
@onready var button_tab_audio: Button = %ButtonTabAudio
@onready var button_tab_controls: Button = %ButtonTabControls
@onready var panel_video: VBoxContainer = %PanelVideo
@onready var panel_graphics: VBoxContainer = %PanelGraphics
@onready var panel_audio: VBoxContainer = %PanelAudio
@onready var panel_controls: VBoxContainer = %PanelControls
@onready var option_button_resolution: OptionButton = %OptionButtonResolution
@onready var option_button_window_mode: OptionButton = %OptionButtonWindowMode
@onready var check_button_vsync: CheckButton = %CheckButtonVsync
@onready var label_hardware_info: Label = %LabelHardwareInfo
@onready var button_auto_detect: Button = %ButtonAutoDetect
@onready var option_button_graphics_preset: OptionButton = %OptionButtonGraphicsPreset
@onready var slider_render_scale: HSlider = %SliderRenderScale
@onready var label_render_scale_val: Label = %LabelRenderScaleVal
@onready var option_button_msaa: OptionButton = %OptionButtonMsaa
@onready var option_button_shadow_quality: OptionButton = %OptionButtonShadowQuality
@onready var option_button_terrain_quality: OptionButton = %OptionButtonTerrainQuality
@onready var option_button_fps_limit: OptionButton = %OptionButtonFpsLimit
@onready var check_button_show_fps: CheckButton = %CheckButtonShowFps
@onready var check_button_glow: CheckButton = %CheckButtonGlow
@onready var check_button_ssao: CheckButton = %CheckButtonSsao
@onready var slider_master: HSlider = %SliderMaster
@onready var label_master_val: Label = %LabelMasterVal
@onready var slider_music: HSlider = %SliderMusic
@onready var label_music_val: Label = %LabelMusicVal
@onready var slider_sfx: HSlider = %SliderSfx
@onready var label_sfx_val: Label = %LabelSfxVal
@onready var slider_sensitivity: HSlider = %SliderSensitivity
@onready var label_sensitivity_val: Label = %LabelSensitivityVal
@onready var slider_gamepad_sensitivity: HSlider = %SliderGamepadSensitivity
@onready var label_gamepad_sensitivity_val: Label = %LabelGamepadSensitivityVal
@onready var check_button_invert_y: CheckButton = %CheckButtonInvertY
@onready var v_box_keybindings: VBoxContainer = %VBoxKeybindings
@onready var v_box_gamepad_bindings: VBoxContainer = %VBoxGamepadBindings
@onready var button_defaults: Button = %ButtonDefaults
@onready var button_apply: Button = %ButtonApply
@onready var button_back: Button = %ButtonBack
@onready var audio_player_hover: AudioStreamPlayer = $AudioPlayerHover
@onready var audio_player_click: AudioStreamPlayer = $AudioPlayerClick

var _current_tab: Tab = Tab.VIDEO
var _listening_action: String = ""
var _listening_button: Button = null
var _listening_is_gamepad: bool = false
var _action_rows: Dictionary = {}
var _gamepad_rows: Dictionary = {}
var _is_syncing_ui: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if panel_main:
		panel_main.theme = HorrorUITheme.get_theme()
	_apply_bottom_button_styles()
	GameSettings.ensure_initialized()
	_setup_options()
	_connect_signals()
	_build_keybindings_list()
	_build_gamepad_bindings_list()
	UISoundHelper.bind_buttons(self, audio_player_hover, null)
	_load_values_from_settings()
	_switch_tab(Tab.VIDEO)


func _populate_option_button(btn: OptionButton, labels: Array[String]) -> void:
	btn.clear()
	for i: int in range(labels.size()):
		btn.add_item(labels[i], i)


func _setup_options() -> void:
	_populate_option_button(option_button_resolution, GameSettings.RESOLUTION_NAMES)
	_populate_option_button(option_button_window_mode, GameSettings.WINDOW_MODE_NAMES)
	_populate_option_button(option_button_graphics_preset, GameSettings.GRAPHICS_PRESET_NAMES)
	_populate_option_button(option_button_msaa, GameSettings.MSAA_NAMES)
	_populate_option_button(option_button_shadow_quality, GameSettings.SHADOW_QUALITY_NAMES)
	_populate_option_button(option_button_terrain_quality, GameSettings.TERRAIN_QUALITY_NAMES)
	_populate_option_button(option_button_fps_limit, GameSettings.FPS_LIMIT_NAMES)


func _connect_signals() -> void:
	button_tab_video.pressed.connect(func() -> void: _switch_tab(Tab.VIDEO))
	button_tab_graphics.pressed.connect(func() -> void: _switch_tab(Tab.GRAPHICS))
	button_tab_audio.pressed.connect(func() -> void: _switch_tab(Tab.AUDIO))
	button_tab_controls.pressed.connect(func() -> void: _switch_tab(Tab.CONTROLS))

	button_auto_detect.pressed.connect(_on_auto_detect_pressed)
	option_button_graphics_preset.item_selected.connect(_on_graphics_preset_selected)
	slider_render_scale.value_changed.connect(_on_render_scale_changed)
	option_button_msaa.item_selected.connect(_on_custom_graphics_changed)
	option_button_shadow_quality.item_selected.connect(_on_custom_graphics_changed)
	option_button_terrain_quality.item_selected.connect(_on_custom_graphics_changed)
	check_button_show_fps.toggled.connect(_on_show_fps_toggled)
	check_button_glow.toggled.connect(_on_custom_graphics_toggled)
	check_button_ssao.toggled.connect(_on_custom_graphics_toggled)

	button_defaults.pressed.connect(_on_defaults_pressed)
	button_apply.pressed.connect(_on_apply_pressed)
	button_back.pressed.connect(_on_back_pressed)

	slider_master.value_changed.connect(_on_master_slider_changed)
	slider_music.value_changed.connect(_on_music_slider_changed)
	slider_sfx.value_changed.connect(_on_sfx_slider_changed)
	slider_sensitivity.value_changed.connect(_on_sensitivity_slider_changed)
	if slider_gamepad_sensitivity:
		slider_gamepad_sensitivity.value_changed.connect(_on_gamepad_sensitivity_slider_changed)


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


func _build_gamepad_bindings_list() -> void:
	if not v_box_gamepad_bindings or not keybinding_row_scene:
		return
	for child: Node in v_box_gamepad_bindings.get_children():
		child.queue_free()
	_gamepad_rows.clear()

	for item: Dictionary in GameSettings.CONFIGURABLE_GAMEPAD_ACTIONS:
		var act: String = String(item["action"])
		var lbl_text: String = String(item["label"])
		var row: KeybindingRow = keybinding_row_scene.instantiate() as KeybindingRow
		if row:
			v_box_gamepad_bindings.add_child(row)
			row.setup(act, lbl_text, GameSettings.get_action_gamepad_name(act))
			row.rebind_requested.connect(_start_listening_gamepad)
			_gamepad_rows[act] = row


func _start_listening_key(action_name: String, btn: Button) -> void:
	_play_click_sound()
	_cancel_listening_key()
	_listening_action = action_name
	_listening_button = btn
	_listening_is_gamepad = false
	btn.text = "[ Presiona tecla... ]"


func _start_listening_gamepad(action_name: String, btn: Button) -> void:
	_play_click_sound()
	_cancel_listening_key()
	_listening_action = action_name
	_listening_button = btn
	_listening_is_gamepad = true
	btn.text = "[ Presiona botón... ]"


func _input(event: InputEvent) -> void:
	if not visible:
		return

	if GameSettings.update_input_device(event):
		_update_keybinding_labels()

	if _listening_action != "":
		if _listening_is_gamepad:
			if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
				_cancel_listening_key()
				get_viewport().set_input_as_handled()
				return
			if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
				var btn_idx: JoyButton = (event as InputEventJoypadButton).button_index
				GameSettings.set_action_gamepad_button(_listening_action, btn_idx)
				if _listening_button:
					_listening_button.text = "[ " + GameSettings.get_action_gamepad_name(_listening_action) + " ]"
				_listening_action = ""
				_listening_button = null
				_listening_is_gamepad = false
				_play_click_sound()
				get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and (event as InputEventKey).pressed:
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

	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.button_index == JOY_BUTTON_LEFT_SHOULDER:
			_switch_tab(posmod(int(_current_tab) - 1, 4) as Tab)
			get_viewport().set_input_as_handled()
			return
		elif jb.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			_switch_tab(((int(_current_tab) + 1) % 4) as Tab)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return

	var is_nav_input: bool = (
		event.is_action_pressed("ui_up")
		or event.is_action_pressed("ui_down")
		or event.is_action_pressed("ui_left")
		or event.is_action_pressed("ui_right")
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
	)
	if is_nav_input:
		var focus_owner: Control = get_viewport().gui_get_focus_owner()
		if not _is_focus_inside_panel(focus_owner):
			_focus_current_tab_first_control()
			get_viewport().set_input_as_handled()


func _is_focus_inside_panel(ctrl: Control) -> bool:
	if ctrl == null or panel_main == null:
		return false
	return ctrl == panel_main or panel_main.is_ancestor_of(ctrl)


func _focus_current_tab_first_control() -> void:
	var target: Control = null
	match _current_tab:
		Tab.VIDEO:
			target = option_button_resolution
		Tab.GRAPHICS:
			target = button_auto_detect
		Tab.AUDIO:
			target = slider_master
		Tab.CONTROLS:
			target = slider_sensitivity
	if target == null or not target.is_visible_in_tree():
		target = button_tab_video
	if target and target.is_inside_tree():
		target.grab_focus()


func _cancel_listening_key() -> void:
	if _listening_button and _listening_action != "":
		var cur_name: String = (
			GameSettings.get_action_gamepad_name(_listening_action)
			if _listening_is_gamepad
			else GameSettings.get_action_key_name(_listening_action)
		)
		_listening_button.text = "[ " + cur_name + " ]"
	_listening_action = ""
	_listening_button = null
	_listening_is_gamepad = false


func _switch_tab(tab: Tab) -> void:
	_cancel_listening_key()
	_current_tab = tab

	panel_video.visible = (tab == Tab.VIDEO)
	panel_graphics.visible = (tab == Tab.GRAPHICS)
	panel_audio.visible = (tab == Tab.AUDIO)
	panel_controls.visible = (tab == Tab.CONTROLS)
	if scroll_container:
		scroll_container.scroll_vertical = 0
	if visible:
		_focus_current_tab_first_control.call_deferred()

	var active_color: Color = Color(0.96, 0.92, 0.86, 1.0)
	var inactive_color: Color = Color(0.62, 0.59, 0.56, 0.9)
	var tab_active_sb: StyleBoxFlat = HorrorUITheme.create_tab_style(true)
	var tab_inactive_sb: StyleBoxFlat = HorrorUITheme.create_tab_style(false)
	var tab_hover_sb: StyleBoxFlat = HorrorUITheme.create_tab_style(false, true)

	var tab_buttons: Array[Array] = [
		[button_tab_video, tab == Tab.VIDEO],
		[button_tab_graphics, tab == Tab.GRAPHICS],
		[button_tab_audio, tab == Tab.AUDIO],
		[button_tab_controls, tab == Tab.CONTROLS],
	]
	for entry: Array in tab_buttons:
		var btn: Button = entry[0] as Button
		var is_act: bool = bool(entry[1])
		btn.flat = false
		btn.add_theme_color_override("font_color", active_color if is_act else inactive_color)
		btn.add_theme_stylebox_override("normal", tab_active_sb if is_act else tab_inactive_sb)
		btn.add_theme_stylebox_override("hover", tab_active_sb if is_act else tab_hover_sb)
		btn.add_theme_stylebox_override("focus", tab_active_sb if is_act else tab_hover_sb)
		btn.add_theme_stylebox_override("pressed", tab_active_sb)


func _apply_bottom_button_styles() -> void:
	var sb_normal: StyleBoxFlat = HorrorUITheme.create_menu_button_style(false)
	var sb_hover: StyleBoxFlat = HorrorUITheme.create_menu_button_style(true)
	var sb_pressed: StyleBoxFlat = HorrorUITheme.create_menu_button_style(false, true)
	for btn: Button in [button_defaults, button_apply, button_back]:
		if btn:
			btn.flat = false
			btn.add_theme_stylebox_override("normal", sb_normal)
			btn.add_theme_stylebox_override("hover", sb_hover)
			btn.add_theme_stylebox_override("focus", sb_hover)
			btn.add_theme_stylebox_override("pressed", sb_pressed)


func _load_values_from_settings() -> void:
	_is_syncing_ui = true
	option_button_resolution.selected = GameSettings.resolution_index
	option_button_window_mode.selected = GameSettings.window_mode_index
	check_button_vsync.button_pressed = GameSettings.vsync_enabled

	label_hardware_info.text = GameSettings.get_hardware_summary()
	_sync_graphics_controls_from_settings()

	slider_master.value = GameSettings.master_volume * 100.0
	label_master_val.text = str(int(slider_master.value)) + "%"

	slider_music.value = GameSettings.music_volume * 100.0
	label_music_val.text = str(int(slider_music.value)) + "%"

	slider_sfx.value = GameSettings.sfx_volume * 100.0
	label_sfx_val.text = str(int(slider_sfx.value)) + "%"

	slider_sensitivity.value = (GameSettings.mouse_sensitivity / 0.002) * 100.0
	label_sensitivity_val.text = "%.1fx" % (slider_sensitivity.value / 100.0)

	if slider_gamepad_sensitivity:
		slider_gamepad_sensitivity.value = (GameSettings.gamepad_sensitivity / 2.4) * 100.0
	if label_gamepad_sensitivity_val:
		label_gamepad_sensitivity_val.text = "%.1fx" % (slider_gamepad_sensitivity.value / 100.0)

	check_button_invert_y.button_pressed = GameSettings.invert_y
	_update_keybinding_labels()
	_is_syncing_ui = false


func _sync_graphics_controls_from_settings() -> void:
	option_button_graphics_preset.selected = GameSettings.graphics_preset
	slider_render_scale.value = roundf(GameSettings.render_scale * 100.0)
	label_render_scale_val.text = str(int(slider_render_scale.value)) + "%"
	option_button_msaa.selected = GameSettings.msaa_index
	option_button_shadow_quality.selected = GameSettings.shadow_quality
	option_button_terrain_quality.selected = GameSettings.terrain_quality
	option_button_fps_limit.selected = GameSettings.fps_limit_index
	check_button_show_fps.button_pressed = GameSettings.show_fps
	check_button_glow.button_pressed = GameSettings.glow_enabled
	check_button_ssao.button_pressed = GameSettings.ssao_enabled


func _on_auto_detect_pressed() -> void:
	_play_click_sound()
	var profile: Dictionary = GameSettings.detect_and_apply_optimal_graphics()
	label_hardware_info.text = String(profile["summary"])
	_is_syncing_ui = true
	_sync_graphics_controls_from_settings()
	_is_syncing_ui = false
	GameSettings.apply_graphics_settings()


func _on_graphics_preset_selected(preset_idx: int) -> void:
	if _is_syncing_ui or preset_idx >= GameSettings.GRAPHICS_PRESET_CUSTOM:
		return
	GameSettings.apply_graphics_preset(preset_idx)
	_is_syncing_ui = true
	_sync_graphics_controls_from_settings()
	_is_syncing_ui = false


func _on_render_scale_changed(val: float) -> void:
	label_render_scale_val.text = str(int(val)) + "%"
	if not _is_syncing_ui:
		option_button_graphics_preset.selected = GameSettings.GRAPHICS_PRESET_CUSTOM


func _on_custom_graphics_changed(_idx: int) -> void:
	if not _is_syncing_ui:
		option_button_graphics_preset.selected = GameSettings.GRAPHICS_PRESET_CUSTOM


func _on_show_fps_toggled(pressed: bool) -> void:
	if _is_syncing_ui:
		return
	GameSettings.show_fps = pressed
	GameSettings.apply_fps_overlay()


func _on_custom_graphics_toggled(_pressed: bool) -> void:
	if not _is_syncing_ui:
		option_button_graphics_preset.selected = GameSettings.GRAPHICS_PRESET_CUSTOM


func _update_keybinding_labels() -> void:
	for act: String in _action_rows.keys():
		var row: KeybindingRow = _action_rows[act] as KeybindingRow
		if row:
			row.update_key_text(GameSettings.get_action_key_name(act))
	for gp_act: String in _gamepad_rows.keys():
		var gp_row: KeybindingRow = _gamepad_rows[gp_act] as KeybindingRow
		if gp_row:
			gp_row.update_key_text(GameSettings.get_action_gamepad_name(gp_act))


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


func _on_gamepad_sensitivity_slider_changed(val: float) -> void:
	if label_gamepad_sensitivity_val:
		label_gamepad_sensitivity_val.text = "%.1fx" % (val / 100.0)
	GameSettings.gamepad_sensitivity = (val / 100.0) * 2.4


func _on_apply_pressed() -> void:
	_play_click_sound()
	_cancel_listening_key()

	GameSettings.resolution_index = option_button_resolution.selected
	GameSettings.window_mode_index = option_button_window_mode.selected
	GameSettings.vsync_enabled = check_button_vsync.button_pressed

	GameSettings.graphics_preset = option_button_graphics_preset.selected
	GameSettings.render_scale = slider_render_scale.value / 100.0
	GameSettings.msaa_index = option_button_msaa.selected
	GameSettings.shadow_quality = option_button_shadow_quality.selected
	GameSettings.terrain_quality = option_button_terrain_quality.selected
	GameSettings.fps_limit_index = option_button_fps_limit.selected
	GameSettings.show_fps = check_button_show_fps.button_pressed
	GameSettings.glow_enabled = check_button_glow.button_pressed
	GameSettings.ssao_enabled = check_button_ssao.button_pressed

	GameSettings.master_volume = slider_master.value / 100.0
	GameSettings.music_volume = slider_music.value / 100.0
	GameSettings.sfx_volume = slider_sfx.value / 100.0

	GameSettings.mouse_sensitivity = (slider_sensitivity.value / 100.0) * 0.002
	if slider_gamepad_sensitivity:
		GameSettings.gamepad_sensitivity = (slider_gamepad_sensitivity.value / 100.0) * 2.4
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
	_focus_current_tab_first_control.call_deferred()
	if panel_main:
		panel_main.modulate.a = 0.0
		var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(panel_main, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false
	back_requested.emit()


func _play_click_sound() -> void:
	if audio_player_click:
		audio_player_click.play()
