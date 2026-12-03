class_name HorrorHUD
extends CanvasLayer

signal rules_closed

@export var rule_card_scene: PackedScene
@export var title_logo_font: FontFile = preload("res://assets/fonts/Cinzel-Regular.ttf")
@export var ending_bg_video: VideoStream = preload("res://assets/video/menu_anim_bg.ogv")
@export var ending_overlay_shader: Shader = preload("res://scenes/ui/main_menu/menu_horror_overlay.gdshader")

@onready var color_rect_vignette: ColorRect = $ColorRectVignette
@onready var label_clock: Label = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/LabelClock
@onready var label_sanity: Label = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/HBoxSanity/LabelSanity
@onready var progress_sanity: ProgressBar = $MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/HBoxSanity/ProgressBarSanity
@onready var sanity_hud_container: MarginContainer = get_node_or_null("MarginContainerSanityHud")
@onready var panel_sanity_hud: PanelContainer = get_node_or_null("MarginContainerSanityHud/PanelSanityHud")
@onready var progress_sanity_hud: ProgressBar = get_node_or_null("MarginContainerSanityHud/PanelSanityHud/MarginSanityHud/ProgressBarSanityHud")
@onready var label_store_status: Label = get_node_or_null("MarginContainerTop/HBoxTop/PanelClockSanity/MarginInternal/VBoxStatus/LabelStoreStatus")
@onready var panel_warning: PanelContainer = $PanelWarning
@onready var label_warning: Label = $PanelWarning/MarginWarning/LabelWarning
@onready var panel_rules_modal: PanelContainer = $PanelRulesModal
@onready var vbox_rules_list: VBoxContainer = $PanelRulesModal/MarginRules/VBoxRules/ScrollRules/VBoxRulesList
@onready var button_close_rules: Button = $PanelRulesModal/MarginRules/VBoxRules/HBoxHeader/ButtonCloseRules
@onready var panel_game_over: ColorRect = $PanelGameOver
@onready var label_game_over_title: Label = get_node_or_null("PanelGameOver/CenterGameOver/VBoxGameOver/LabelGameOverTitle")
@onready var label_death_reason: Label = $PanelGameOver/CenterGameOver/VBoxGameOver/LabelDeathReason
@onready var button_retry: Button = $PanelGameOver/CenterGameOver/VBoxGameOver/HBoxButtons/ButtonRetry
@onready var button_main_menu: Button = $PanelGameOver/CenterGameOver/VBoxGameOver/HBoxButtons/ButtonMainMenu
@onready var timer_warning: Timer = $TimerWarning
@onready var audio_ui_click: AudioStreamPlayer = $AudioUIClick
@onready var audio_sanity_whispers: AudioStreamPlayer = get_node_or_null("AudioSanityWhispers")

var is_rules_open: bool = false
var is_game_over: bool = false
var _pulse_phase: float = 0.0
var _current_sanity: float = 100.0
var _displayed_sanity: float = 100.0
var _smoothed_stress: float = 0.0
var _shock_impulse: float = 0.0
var _sanity_material: ShaderMaterial = null
var _fill_style: StyleBoxFlat = null
var _hud_fill_style: StyleBoxFlat = null
var _hud_panel_style: StyleBoxFlat = null
var _kill_flash_rect: ColorRect = null
var _ending_focus_button: Button = null


func _ready() -> void:
	add_to_group("horror_hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	if color_rect_vignette:
		_sanity_material = color_rect_vignette.material as ShaderMaterial
	if progress_sanity:
		_fill_style = progress_sanity.get_theme_stylebox("fill") as StyleBoxFlat
	if progress_sanity_hud:
		var base_fill: StyleBox = progress_sanity_hud.get_theme_stylebox("fill")
		if base_fill is StyleBoxFlat:
			_hud_fill_style = (base_fill as StyleBoxFlat).duplicate() as StyleBoxFlat
			progress_sanity_hud.add_theme_stylebox_override("fill", _hud_fill_style)
	if panel_sanity_hud:
		var base_panel: StyleBox = panel_sanity_hud.get_theme_stylebox("panel")
		if base_panel is StyleBoxFlat:
			_hud_panel_style = (base_panel as StyleBoxFlat).duplicate() as StyleBoxFlat
			panel_sanity_hud.add_theme_stylebox_override("panel", _hud_panel_style)
	_populate_rules()
	if timer_warning:
		timer_warning.timeout.connect(_on_timer_warning_timeout)
	if button_close_rules:
		button_close_rules.pressed.connect(close_rules_modal)
	if button_retry:
		button_retry.pressed.connect(_on_button_retry_pressed)
	if button_main_menu:
		button_main_menu.pressed.connect(_on_button_main_menu_pressed)
	UISoundHelper.bind_buttons(self, null, audio_ui_click)
	update_sanity(100.0)
	set_store_open_status(false)


func set_store_open_status(is_open: bool, customers_served: int = 0, target_customers: int = 5) -> void:
	if not label_store_status:
		return
	if not is_open:
		label_store_status.text = "🔴 CERRADO: Activa el cartel en la puerta [E]"
		label_store_status.add_theme_color_override("font_color", Color(1.0, 0.78, 0.22))
	elif customers_served >= target_customers:
		label_store_status.text = "⭐ CUOTA CUMPLIDA (%d/%d) — Resiste hasta las 6:00 AM" % [customers_served, target_customers]
		label_store_status.add_theme_color_override("font_color", Color(0.96, 0.82, 0.34))
	else:
		label_store_status.text = "🟢 TIENDA ABIERTA — Clientes: %d / %d" % [customers_served, target_customers]
		label_store_status.add_theme_color_override("font_color", Color(0.35, 0.95, 0.55))


func _populate_rules() -> void:
	if not vbox_rules_list or not rule_card_scene:
		return
	for child: Node in vbox_rules_list.get_children():
		child.queue_free()

	for rule: Dictionary in HorrorRulesData.get_rules():
		var card: RuleCard = rule_card_scene.instantiate() as RuleCard
		if card:
			vbox_rules_list.add_child(card)
			card.setup(String(rule.get("title", "REGLA")), String(rule.get("description", "")))


func _input(event: InputEvent) -> void:
	GameSettings.update_input_device(event)
	if not is_game_over:
		return
	var is_gp_nav: bool = (
		(event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
		or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4)
	)
	if is_gp_nav and get_viewport().gui_get_focus_owner() == null:
		if _ending_focus_button and is_instance_valid(_ending_focus_button) and not _ending_focus_button.disabled:
			_ending_focus_button.grab_focus()
		elif button_retry and button_retry.visible and button_retry.is_inside_tree():
			button_retry.grab_focus()


func _unhandled_input(_event: InputEvent) -> void:
	pass


func _process(delta: float) -> void:
	_update_sanity_effect(delta)
	_update_sanity_hud_visuals(delta)


func _on_timer_warning_timeout() -> void:
	if panel_warning:
		panel_warning.visible = false


func _update_sanity_effect(delta: float) -> void:
	var target_stress: float = 0.0 if is_game_over else clampf((86.0 - _current_sanity) / 86.0, 0.0, 1.0)
	_smoothed_stress = lerpf(_smoothed_stress, target_stress, clampf(delta * 3.2, 0.0, 1.0))
	_shock_impulse = move_toward(_shock_impulse, 0.0, delta * 1.15)
	_pulse_phase += delta * (1.5 + _smoothed_stress * 3.2)

	var effect_active: bool = not is_game_over and (_smoothed_stress > 0.004 or _shock_impulse > 0.004)
	if color_rect_vignette:
		color_rect_vignette.visible = effect_active
		if effect_active and _sanity_material:
			_sanity_material.set_shader_parameter("sanity_stress", _smoothed_stress)
			_sanity_material.set_shader_parameter("shock_impulse", _shock_impulse)
			_sanity_material.set_shader_parameter("pulse_phase", _pulse_phase)

	_update_sanity_whispers(delta)


func _update_sanity_whispers(delta: float) -> void:
	if audio_sanity_whispers == null or audio_sanity_whispers.stream == null:
		return
	var should_whisper: bool = not is_game_over and not get_tree().paused and _smoothed_stress >= 0.48
	if should_whisper:
		var whisper_t: float = clampf((_smoothed_stress - 0.48) / 0.52, 0.0, 1.0)
		var target_db: float = lerpf(-28.0, -14.0, whisper_t)
		audio_sanity_whispers.volume_db = lerpf(audio_sanity_whispers.volume_db, target_db, clampf(delta * 2.5, 0.0, 1.0))
		audio_sanity_whispers.pitch_scale = lerpf(0.96, 0.84, whisper_t)
		if not audio_sanity_whispers.playing:
			audio_sanity_whispers.play()
	elif audio_sanity_whispers.playing:
		audio_sanity_whispers.volume_db = move_toward(audio_sanity_whispers.volume_db, -42.0, delta * 24.0)
		if audio_sanity_whispers.volume_db <= -40.0:
			audio_sanity_whispers.stop()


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
	var prev_sanity: float = _current_sanity
	_current_sanity = clampf(sanity_value, 0.0, 100.0)
	var drop: float = prev_sanity - _current_sanity
	if drop >= 4.0 and not is_game_over:
		_shock_impulse = clampf(_shock_impulse + clampf(drop / 28.0, 0.25, 0.9), 0.0, 1.0)
	if progress_sanity:
		progress_sanity.value = _current_sanity
	if label_sanity:
		label_sanity.text = "CORDURA: %d%%" % int(round(_current_sanity))

	var bar_color: Color = _get_sanity_color(_current_sanity)
	if _fill_style:
		_fill_style.bg_color = bar_color
	if _hud_fill_style:
		_hud_fill_style.bg_color = bar_color


func _get_sanity_color(value: float) -> Color:
	if value > 65.0:
		return Color(0.42, 0.84, 0.62, 0.95)
	if value > 35.0:
		return Color(0.95, 0.70, 0.24, 0.95)
	return Color(0.92, 0.20, 0.18, 0.98)


func _update_sanity_hud_visuals(delta: float) -> void:
	if sanity_hud_container == null:
		return
	sanity_hud_container.visible = not is_game_over
	if is_game_over:
		return

	_displayed_sanity = lerpf(_displayed_sanity, _current_sanity, clampf(delta * 8.0, 0.0, 1.0))
	if progress_sanity_hud:
		progress_sanity_hud.value = _displayed_sanity

	if _hud_panel_style:
		var base_color: Color = _get_sanity_color(_current_sanity)
		var border_alpha: float = 0.55
		if _current_sanity <= 35.0:
			var pulse: float = 0.5 + 0.5 * sin(_pulse_phase * 2.1)
			border_alpha = lerpf(0.45, 0.98, pulse)
		_hud_panel_style.border_color = Color(base_color.r, base_color.g, base_color.b, border_alpha)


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
	if timer_warning:
		timer_warning.start(duration)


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
	rules_closed.emit()


func get_current_sanity() -> float:
	return _current_sanity


func prepare_for_kill_animation() -> void:
	is_rules_open = false
	if sanity_hud_container:
		sanity_hud_container.visible = false
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if panel_warning:
		panel_warning.visible = false


func trigger_kill_impact_flash() -> void:
	_shock_impulse = 1.0
	if _kill_flash_rect == null:
		_kill_flash_rect = ColorRect.new()
		_kill_flash_rect.name = "KillImpactFlash"
		_kill_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_kill_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_kill_flash_rect)
	_kill_flash_rect.color = Color(0.62, 0.02, 0.02, 0.72)
	_kill_flash_rect.visible = true
	var flash_tween: Tween = create_tween()
	flash_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flash_tween.tween_property(_kill_flash_rect, "color", Color(0.18, 0.0, 0.0, 0.35), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash_tween.tween_property(_kill_flash_rect, "color", Color(0.0, 0.0, 0.0, 0.96), 0.56).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func show_game_over(reason: String) -> void:
	is_game_over = true
	is_rules_open = false
	get_tree().call_group("phone_dialogue", "force_close", false, true)
	if _kill_flash_rect:
		_kill_flash_rect.visible = false
	if sanity_hud_container:
		sanity_hud_container.visible = false
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if panel_warning:
		panel_warning.visible = false
	if label_game_over_title:
		label_game_over_title.text = "EL ENTE OSCURO TE ALCANZÓ"
		label_game_over_title.add_theme_color_override("font_color", Color(0.95, 0.12, 0.12))
	if label_death_reason:
		label_death_reason.text = reason
	if panel_game_over:
		panel_game_over.modulate.a = 0.0
		panel_game_over.visible = true
		var fade_tween: Tween = create_tween()
		fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade_tween.tween_property(panel_game_over, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	if button_retry and button_main_menu:
		button_retry.focus_neighbor_right = button_main_menu.get_path()
		button_main_menu.focus_neighbor_left = button_retry.get_path()
	_ending_focus_button = button_retry
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if button_retry and button_retry.is_inside_tree():
		button_retry.grab_focus()


func _compute_shift_rank(customers_served: int, rules_violated: int, sanity: float) -> String:
	if rules_violated == 0 and sanity >= 80.0 and customers_served >= 3:
		return "S"
	if rules_violated <= 1 and sanity >= 55.0:
		return "A"
	if sanity >= 30.0:
		return "B"
	return "C"


func show_shift_complete(customers_served: int, rules_violated: int, sanity: float, rules_survived: int = 0) -> void:
	is_game_over = true
	is_rules_open = false
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if panel_warning:
		panel_warning.visible = false
	var rank: String = _compute_shift_rank(customers_served, rules_violated, sanity)
	if label_game_over_title:
		label_game_over_title.text = "TURNO COMPLETADO — 6:00 AM"
		label_game_over_title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.36))
	if label_death_reason:
		label_death_reason.text = (
			"Sobreviviste tu primera noche en la tienda.\n\n"
			+ "Clientes atendidos: %d   ·   Reglas superadas: %d   ·   Rotas: %d\n"
			+ "Cordura restante: %d%%   ·   Rango del turno: %s"
		) % [customers_served, rules_survived, rules_violated, int(round(sanity)), rank]
	if panel_game_over:
		panel_game_over.visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if button_retry and button_retry.is_inside_tree():
		button_retry.grab_focus()


func show_borvia_title_cut(_customers_served: int = 0, _rules_violated: int = 0, _sanity: float = 100.0, _rules_survived: int = 0) -> void:
	is_game_over = true
	is_rules_open = false
	layer = 95
	if panel_rules_modal:
		panel_rules_modal.visible = false
	if panel_warning:
		panel_warning.visible = false
	if panel_game_over:
		panel_game_over.visible = false

	var overlay := ColorRect.new()
	overlay.name = "BorviaTitleCutOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)

	var video_bg := VideoStreamPlayer.new()
	video_bg.name = "VideoEndingBackground"
	video_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	video_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video_bg.expand = true
	video_bg.loop = true
	video_bg.process_mode = Node.PROCESS_MODE_ALWAYS
	video_bg.modulate = Color(0.74, 0.72, 0.78, 0.0)
	if ending_bg_video:
		video_bg.stream = ending_bg_video
	overlay.add_child(video_bg)
	if ending_bg_video:
		video_bg.play()

	var shader_rect := ColorRect.new()
	shader_rect.name = "EndingHorrorOverlay"
	shader_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	shader_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ending_overlay_shader:
		var mat := ShaderMaterial.new()
		mat.shader = ending_overlay_shader
		mat.set_shader_parameter("grain_strength", 0.065)
		mat.set_shader_parameter("scanline_strength", 0.08)
		mat.set_shader_parameter("vignette_strength", 0.94)
		mat.set_shader_parameter("left_scrim_strength", 0.22)
		mat.set_shader_parameter("glitch_amount", 0.0)
		shader_rect.material = mat
	else:
		shader_rect.color = Color(0.0, 0.0, 0.0, 0.45)
	overlay.add_child(shader_rect)

	var center := CenterContainer.new()
	center.name = "CenterEndingContent"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.name = "VBoxEndingContent"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	vbox.add_theme_constant_override("separation", 24)
	center.add_child(vbox)

	var logo_label := Label.new()
	logo_label.name = "LabelBorviaTitle"
	logo_label.text = "B O R V I A"
	logo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title_settings := LabelSettings.new()
	title_settings.font = title_logo_font
	title_settings.font_size = 96
	title_settings.font_color = Color(0.94, 0.91, 0.85, 1.0)
	title_settings.outline_size = 2
	title_settings.outline_color = Color(0.05, 0.01, 0.01, 0.95)
	title_settings.shadow_size = 14
	title_settings.shadow_color = Color(0.32, 0.02, 0.02, 0.82)
	title_settings.shadow_offset = Vector2(0, 4)
	logo_label.label_settings = title_settings
	logo_label.modulate.a = 0.0
	vbox.add_child(logo_label)

	var footer := VBoxContainer.new()
	footer.name = "VBoxComingSoon"
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.mouse_filter = Control.MOUSE_FILTER_PASS
	footer.add_theme_constant_override("separation", 24)
	footer.modulate.a = 0.0
	vbox.add_child(footer)

	var coming_soon_label := Label.new()
	coming_soon_label.name = "LabelComingSoon"
	coming_soon_label.text = "P R Ó X I M A M E N T E"
	coming_soon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coming_soon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coming_soon_label.add_theme_font_size_override("font_size", 28)
	coming_soon_label.add_theme_color_override("font_color", Color(0.86, 0.24, 0.2, 0.96))
	if title_logo_font:
		coming_soon_label.add_theme_font_override("font", title_logo_font)
	footer.add_child(coming_soon_label)

	var btn_row := HBoxContainer.new()
	btn_row.name = "HBoxEndingButtons"
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.mouse_filter = Control.MOUSE_FILTER_PASS
	btn_row.add_theme_constant_override("separation", 20)
	footer.add_child(btn_row)

	var btn_retry_end := Button.new()
	btn_retry_end.name = "ButtonRetryEnding"
	btn_retry_end.text = "Volver a jugar"
	btn_retry_end.custom_minimum_size = Vector2(180, 44)
	btn_retry_end.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	btn_retry_end.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_row.add_child(btn_retry_end)

	var btn_menu_end := Button.new()
	btn_menu_end.name = "ButtonMainMenuEnding"
	btn_menu_end.text = "Menú principal"
	btn_menu_end.custom_minimum_size = Vector2(180, 44)
	btn_menu_end.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	btn_menu_end.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_row.add_child(btn_menu_end)

	btn_retry_end.focus_neighbor_right = btn_menu_end.get_path()
	btn_menu_end.focus_neighbor_left = btn_retry_end.get_path()
	_ending_focus_button = btn_menu_end

	btn_retry_end.pressed.connect(func() -> void:
		btn_retry_end.disabled = true
		btn_menu_end.disabled = true
		btn_retry_end.text = "Cargando..."
		_on_button_retry_pressed()
	)
	btn_menu_end.pressed.connect(func() -> void:
		btn_retry_end.disabled = true
		btn_menu_end.disabled = true
		btn_menu_end.text = "Saliendo..."
		_on_button_main_menu_pressed()
	)

	UISoundHelper.bind_buttons(overlay, null, audio_ui_click)
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_interval(0.45)
	tween.tween_property(video_bg, "modulate:a", 1.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.35)
	tween.tween_property(logo_label, "modulate:a", 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.8)
	tween.tween_property(footer, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(btn_menu_end):
			btn_menu_end.grab_focus()
	)


func _on_button_retry_pressed() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()


func _on_button_main_menu_pressed() -> void:
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var scene_mgr: Node = get_node_or_null("/root/SceneManager")
	if scene_mgr and scene_mgr.has_method("transition_to_scene"):
		scene_mgr.call("transition_to_scene", "res://scenes/ui/main_menu/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu/main_menu.tscn")
