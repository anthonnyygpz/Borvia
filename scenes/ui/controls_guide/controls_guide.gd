class_name ControlsGuide
extends PanelContainer

const AUTO_HIDE_ACTIVE_SECONDS: float = 38.0
const COMPLETE_HIDE_DELAY: float = 2.2
const CORE_ACTIONS_TO_DISMISS: int = 3

const GUIDE_ITEMS: Array[Dictionary] = [
	{"action": "flashlight", "label": "Linterna", "core": true},
	{"action": "interact", "label": "Interactuar / Agarrar", "core": true},
	{"action": "run", "label": "Correr (estamina)", "core": true},
	{"action": "check_watch", "label": "Ver reloj y hoja", "core": true},
	{"action": "drop_box", "label": "Soltar caja / café", "core": false},
	{"action": "pause", "label": "Pausa y controles", "core": false},
]

@export var title_font: FontFile
@export var body_font: FontFile

var _rows: Dictionary = {}
var _completed_actions: Dictionary = {}
var _last_using_gamepad: bool = false
var _last_gamepad_brand: int = -1
var _active_elapsed: float = 0.0
var _pulse_time: float = 0.0
var _dismissed: bool = false
var _dismiss_scheduled: bool = false
var _fade_tween: Tween = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_refresh_keycap_labels()
	modulate.a = 0.0
	var intro_tween: Tween = create_tween()
	intro_tween.tween_interval(0.35)
	intro_tween.tween_property(self, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if _dismissed:
		return
	if GameSettings.update_input_device(event):
		_refresh_keycap_labels()

	if SceneManager.is_input_locked or get_tree().paused:
		return

	for item: Dictionary in GUIDE_ITEMS:
		var action_name: String = String(item["action"])
		if action_name == "pause":
			continue
		if not _completed_actions.has(action_name) and event.is_action_pressed(action_name):
			_mark_action_completed(action_name)


func _process(delta: float) -> void:
	if _dismissed:
		return

	if (
		GameSettings.is_using_gamepad != _last_using_gamepad
		or int(GameSettings.gamepad_brand) != _last_gamepad_brand
	):
		_refresh_keycap_labels()

	_pulse_time += delta
	_update_flashlight_highlight()

	if _dismiss_scheduled or SceneManager.is_input_locked or get_tree().paused:
		return

	_active_elapsed += delta
	if _active_elapsed >= AUTO_HIDE_ACTIVE_SECONDS:
		_schedule_dismiss(0.2)


func _build_ui() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.04, 0.05, 0.78)
	panel_style.border_width_left = 3
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.90, 0.72, 0.34, 0.52)
	panel_style.corner_radius_top_left = 4
	panel_style.corner_radius_top_right = 4
	panel_style.corner_radius_bottom_right = 4
	panel_style.corner_radius_bottom_left = 4
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_bottom = 10.0
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	panel_style.shadow_size = 8
	add_theme_stylebox_override("panel", panel_style)

	var vbox := VBoxContainer.new()
	vbox.name = "VBoxControlsGuide"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var header := Label.new()
	header.name = "LabelGuideHeader"
	header.text = "CONTROLES BÁSICOS"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if title_font:
		header.add_theme_font_override("font", title_font)
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", Color(0.95, 0.80, 0.44, 0.96))
	vbox.add_child(header)

	var divider := ColorRect.new()
	divider.name = "DividerGuide"
	divider.custom_minimum_size = Vector2(0, 1)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = Color(0.88, 0.80, 0.64, 0.18)
	vbox.add_child(divider)

	for item: Dictionary in GUIDE_ITEMS:
		var action_name: String = String(item["action"])
		var row_box := HBoxContainer.new()
		row_box.name = "Row" + action_name.to_pascal_case()
		row_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_box.add_theme_constant_override("separation", 9)
		vbox.add_child(row_box)

		var badge := PanelContainer.new()
		badge.name = "KeyBadge"
		badge.custom_minimum_size = Vector2(46, 22)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var badge_style := _create_keycap_style()
		badge.add_theme_stylebox_override("panel", badge_style)
		row_box.add_child(badge)

		var key_lbl := Label.new()
		key_lbl.name = "KeyLabel"
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_lbl.add_theme_font_size_override("font_size", 12)
		key_lbl.add_theme_color_override("font_color", Color(0.96, 0.95, 0.91, 1.0))
		badge.add_child(key_lbl)

		var desc_lbl := Label.new()
		desc_lbl.name = "DescLabel"
		desc_lbl.text = String(item["label"])
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if body_font:
			desc_lbl.add_theme_font_override("font", body_font)
		desc_lbl.add_theme_font_size_override("font_size", 17)
		desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.86, 0.95))
		row_box.add_child(desc_lbl)

		var check_lbl := Label.new()
		check_lbl.name = "CheckLabel"
		check_lbl.text = ""
		check_lbl.custom_minimum_size = Vector2(14, 0)
		check_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		check_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		check_lbl.add_theme_font_size_override("font_size", 13)
		check_lbl.add_theme_color_override("font_color", Color(0.42, 0.88, 0.56, 0.95))
		row_box.add_child(check_lbl)

		_rows[action_name] = {
			"row": row_box,
			"badge_style": badge_style,
			"key_label": key_lbl,
			"desc_label": desc_lbl,
			"check_label": check_lbl,
		}


func _create_keycap_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.14, 0.145, 0.17, 0.94)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 2
	style.border_color = Color(0.88, 0.85, 0.78, 0.62)
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_right = 3
	style.corner_radius_bottom_left = 3
	style.content_margin_left = 6.0
	style.content_margin_top = 1.0
	style.content_margin_right = 6.0
	style.content_margin_bottom = 2.0
	return style


func _refresh_keycap_labels() -> void:
	_last_using_gamepad = GameSettings.is_using_gamepad
	_last_gamepad_brand = int(GameSettings.gamepad_brand)

	for item: Dictionary in GUIDE_ITEMS:
		var action_name: String = String(item["action"])
		var row_data: Dictionary = _rows.get(action_name, {})
		var key_lbl: Label = row_data.get("key_label") as Label
		if key_lbl == null:
			continue
		if action_name == "pause":
			if GameSettings.is_using_gamepad:
				key_lbl.text = "Options" if GameSettings.gamepad_brand == GameSettings.GamepadBrand.PLAYSTATION else "Menu"
			else:
				key_lbl.text = "Esc"
		else:
			key_lbl.text = GameSettings.get_prompt_label(action_name)


func _update_flashlight_highlight() -> void:
	var row_data: Dictionary = _rows.get("flashlight", {})
	if row_data.is_empty():
		return
	var badge_style: StyleBoxFlat = row_data.get("badge_style") as StyleBoxFlat
	var desc_lbl: Label = row_data.get("desc_label") as Label
	if badge_style == null or desc_lbl == null:
		return

	if _completed_actions.has("flashlight"):
		return

	var pulse: float = sin(_pulse_time * 3.8) * 0.5 + 0.5
	badge_style.border_color = Color(0.98, 0.78, 0.30, lerpf(0.65, 1.0, pulse))
	badge_style.bg_color = Color(
		lerpf(0.16, 0.28, pulse),
		lerpf(0.14, 0.21, pulse),
		lerpf(0.10, 0.08, pulse),
		0.95
	)
	desc_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))


func _mark_action_completed(action_name: String) -> void:
	_completed_actions[action_name] = true
	var row_data: Dictionary = _rows.get(action_name, {})
	if not row_data.is_empty():
		var badge_style: StyleBoxFlat = row_data.get("badge_style") as StyleBoxFlat
		var desc_lbl: Label = row_data.get("desc_label") as Label
		var check_lbl: Label = row_data.get("check_label") as Label
		if badge_style:
			badge_style.bg_color = Color(0.10, 0.16, 0.12, 0.82)
			badge_style.border_color = Color(0.42, 0.84, 0.56, 0.55)
		if desc_lbl:
			desc_lbl.add_theme_color_override("font_color", Color(0.68, 0.72, 0.68, 0.68))
		if check_lbl:
			check_lbl.text = "✓"

	var completed_core: int = 0
	for item: Dictionary in GUIDE_ITEMS:
		if bool(item["core"]) and _completed_actions.has(String(item["action"])):
			completed_core += 1

	if _completed_actions.has("flashlight") and completed_core >= CORE_ACTIONS_TO_DISMISS:
		_schedule_dismiss(COMPLETE_HIDE_DELAY)


func _schedule_dismiss(delay_seconds: float) -> void:
	if _dismiss_scheduled or _dismissed:
		return
	_dismiss_scheduled = true
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	if delay_seconds > 0.0:
		_fade_tween.tween_interval(delay_seconds)
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fade_tween.tween_callback(func() -> void:
		_dismissed = true
		visible = false
	)
