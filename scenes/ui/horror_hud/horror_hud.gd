class_name HorrorHUD
extends CanvasLayer

@onready var color_rect_vignette: ColorRect = $ColorRectVignette
@onready var label_clock: Label = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/LabelClock
@onready var label_sanity: Label = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/HBoxSanity/LabelSanity
@onready var progress_sanity: ProgressBar = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/HBoxSanity/ProgressBarSanity
@onready var label_rules_hint: Label = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/LabelRulesHint
@onready var panel_warning: PanelContainer = $PanelWarning
@onready var label_warning: Label = $PanelWarning/MarginWarning/LabelWarning
@onready var panel_rules_modal: PanelContainer = $PanelRulesModal
@onready var vbox_rules_list: VBoxContainer = $PanelRulesModal/MarginRules/VBoxRules/ScrollRules/VBoxRulesList
@onready var button_close_rules: Button = $PanelRulesModal/MarginRules/VBoxRules/HBoxHeader/ButtonCloseRules
@onready var panel_game_over: ColorRect = $PanelGameOver
@onready var label_death_reason: Label = $PanelGameOver/CenterGameOver/VBoxGameOver/LabelDeathReason
@onready var button_retry: Button = $PanelGameOver/CenterGameOver/VBoxGameOver/HBoxButtons/ButtonRetry
@onready var button_main_menu: Button = $PanelGameOver/CenterGameOver/VBoxGameOver/HBoxButtons/ButtonMainMenu
@onready var audio_ui_click: AudioStreamPlayer = $AudioUIClick

var is_rules_open: bool = false
var is_game_over: bool = false
var _warning_timer: float = 0.0
var _pulse_time: float = 0.0
var _current_sanity: float = 100.0
var _fill_style: StyleBoxFlat = null


func _ready() -> void:
	add_to_group("horror_hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_sanity_bar_style()
	_populate_rules()
	if panel_warning:
		panel_warning.visible = false
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if panel_game_over:
		panel_game_over.visible = false
	if button_close_rules:
		button_close_rules.pressed.connect(close_rules_modal)
	if button_retry:
		button_retry.pressed.connect(_on_button_retry_pressed)
	if button_main_menu:
		button_main_menu.pressed.connect(_on_button_main_menu_pressed)
	update_sanity(100.0)


func _setup_sanity_bar_style() -> void:
	if not progress_sanity:
		return
	_fill_style = StyleBoxFlat.new()
	_fill_style.bg_color = Color(0.2, 0.85, 0.55, 0.95)
	_fill_style.set_corner_radius_all(4)
	progress_sanity.add_theme_stylebox_override("fill", _fill_style)


func _populate_rules() -> void:
	if not vbox_rules_list:
		return
	for child: Node in vbox_rules_list.get_children():
		child.queue_free()

	var rules: Array[Dictionary] = HorrorRulesData.get_rules()
	for rule: Dictionary in rules:
		var card: PanelContainer = PanelContainer.new()
		var card_style: StyleBoxFlat = StyleBoxFlat.new()
		card_style.bg_color = Color(0.11, 0.09, 0.09, 0.92)
		card_style.border_color = Color(0.55, 0.14, 0.14, 0.8)
		card_style.set_border_width_all(1)
		card_style.set_corner_radius_all(6)
		card_style.content_margin_left = 14.0
		card_style.content_margin_right = 14.0
		card_style.content_margin_top = 10.0
		card_style.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", card_style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)

		var title_lbl: Label = Label.new()
		title_lbl.text = String(rule.get("title", "REGLA"))
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28))
		title_lbl.add_theme_font_size_override("font_size", 16)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = String(rule.get("description", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.9, 0.86))
		desc_lbl.add_theme_font_size_override("font_size", 14)

		vbox.add_child(title_lbl)
		vbox.add_child(desc_lbl)
		card.add_child(vbox)
		vbox_rules_list.add_child(card)


func _unhandled_input(event: InputEvent) -> void:
	if is_game_over:
		return
	if get_tree().paused:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.keycode == KEY_TAB or key_event.physical_keycode == KEY_TAB:
			toggle_rules_modal()
			var vp: Viewport = get_viewport()
			if vp:
				vp.set_input_as_handled()


func _process(delta: float) -> void:
	_pulse_time += delta

	if _warning_timer > 0.0:
		_warning_timer -= delta
		if _warning_timer <= 0.0 and panel_warning:
			panel_warning.visible = false

	_update_vignette()


func _update_vignette() -> void:
	if not color_rect_vignette:
		return
	if is_game_over:
		color_rect_vignette.color = Color(0.25, 0.0, 0.0, 0.78)
		return

	var deficit: float = clampf((100.0 - _current_sanity) / 100.0, 0.0, 1.0)
	if deficit <= 0.15:
		color_rect_vignette.color = Color(0.15, 0.0, 0.0, 0.0)
		return

	var pulse: float = (sin(_pulse_time * (2.5 + deficit * 5.0)) * 0.5 + 0.5)
	var alpha: float = clampf((deficit - 0.15) * 0.55 + pulse * deficit * 0.18, 0.0, 0.68)
	color_rect_vignette.color = Color(0.28, 0.0, 0.02, alpha)


func update_clock(time_str: String, is_3am_event: bool = false) -> void:
	if not label_clock:
		return
	if is_3am_event:
		label_clock.text = "🕒 " + time_str + "  [¡NO SALGAS!]"
		label_clock.add_theme_color_override("font_color", Color(1.0, 0.18, 0.18))
	else:
		label_clock.text = "🕒 TURNO: " + time_str
		label_clock.add_theme_color_override("font_color", Color(0.95, 0.95, 0.9))


func update_sanity(sanity_value: float) -> void:
	_current_sanity = clampf(sanity_value, 0.0, 100.0)
	if progress_sanity:
		progress_sanity.value = _current_sanity
	if label_sanity:
		label_sanity.text = "CORDURA: %d%%" % int(round(_current_sanity))

	if _fill_style:
		if _current_sanity > 60.0:
			_fill_style.bg_color = Color(0.22, 0.85, 0.52, 0.95)
		elif _current_sanity > 30.0:
			_fill_style.bg_color = Color(0.95, 0.68, 0.15, 0.95)
		else:
			_fill_style.bg_color = Color(0.92, 0.14, 0.14, 0.95)


func show_warning(message: String, is_danger: bool = false, duration: float = 5.5) -> void:
	if message.is_empty():
		return
	if label_warning:
		label_warning.text = message
		label_warning.add_theme_color_override(
			"font_color",
			Color(1.0, 0.25, 0.25) if is_danger else Color(0.96, 0.88, 0.65)
		)
	if panel_warning:
		panel_warning.visible = true
	_warning_timer = duration


func toggle_rules_modal() -> void:
	if is_rules_open:
		close_rules_modal()
	else:
		open_rules_modal()


func open_rules_modal() -> void:
	if is_game_over:
		return
	is_rules_open = true
	if panel_rules_modal:
		panel_rules_modal.visible = true
	if audio_ui_click:
		audio_ui_click.play()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func close_rules_modal() -> void:
	if not is_rules_open:
		return
	is_rules_open = false
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if audio_ui_click:
		audio_ui_click.play()
	if not get_tree().paused and not is_game_over:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func show_game_over(reason: String) -> void:
	is_game_over = true
	is_rules_open = false
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if panel_warning:
		panel_warning.visible = false
	if label_death_reason:
		label_death_reason.text = reason
	if panel_game_over:
		panel_game_over.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if button_retry and button_retry.is_inside_tree():
		button_retry.grab_focus()


func _on_button_retry_pressed() -> void:
	if audio_ui_click:
		audio_ui_click.play()
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()


func _on_button_main_menu_pressed() -> void:
	if audio_ui_click:
		audio_ui_click.play()
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var scene_mgr: Node = get_node_or_null("/root/SceneManager")
	if scene_mgr and scene_mgr.has_method("transition_to_scene"):
		scene_mgr.call("transition_to_scene", "res://scenes/ui/main_menu/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu/main_menu.tscn")
