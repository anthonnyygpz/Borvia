class_name HorrorUITheme
extends RefCounted

const COLOR_TEXT_BRIGHT := Color(0.95, 0.92, 0.87, 1.0)
const COLOR_TEXT_NORMAL := Color(0.78, 0.75, 0.7, 0.94)
const COLOR_TEXT_MUTED := Color(0.56, 0.53, 0.5, 0.88)
const COLOR_CRIMSON := Color(0.8, 0.1, 0.1, 0.95)
const COLOR_CRIMSON_SOFT := Color(0.55, 0.08, 0.08, 0.5)
const COLOR_CRIMSON_BRIGHT := Color(0.96, 0.24, 0.2, 1.0)
const COLOR_BG_DARK := Color(0.055, 0.045, 0.05, 0.94)
const COLOR_BG_HOVER := Color(0.16, 0.02, 0.024, 0.62)
const COLOR_BG_PRESSED := Color(0.28, 0.03, 0.035, 0.82)

static var _cached_theme: Theme = null


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	_cached_theme = _build_theme()
	return _cached_theme


static func create_menu_button_style(is_hover: bool, is_pressed: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	sb.content_margin_right = 24.0
	if is_pressed:
		sb.content_margin_left = 26.0
		sb.bg_color = COLOR_BG_PRESSED
		sb.border_width_left = 4
		sb.border_color = COLOR_CRIMSON_BRIGHT
	elif is_hover:
		sb.content_margin_left = 22.0
		sb.bg_color = COLOR_BG_HOVER
		sb.border_width_left = 3
		sb.border_color = COLOR_CRIMSON
		sb.shadow_color = Color(0.35, 0.02, 0.02, 0.35)
		sb.shadow_size = 6
	else:
		sb.content_margin_left = 14.0
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.border_width_left = 2
		sb.border_color = Color(0.45, 0.08, 0.08, 0.28)
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_right = 2
	return sb


static func create_tab_style(is_active: bool, is_hover: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 8.0
	sb.bg_color = Color(0.14, 0.02, 0.022, 0.35) if (is_active or is_hover) else Color(0.0, 0.0, 0.0, 0.0)
	sb.border_width_bottom = 2 if is_active else (1 if is_hover else 0)
	sb.border_color = COLOR_CRIMSON if is_active else COLOR_CRIMSON_SOFT
	return sb


static func _build_theme() -> Theme:
	var t := Theme.new()
	_style_buttons(t)
	_style_option_buttons(t)
	_style_sliders(t)
	_style_separators_and_scroll(t)
	t.set_color("font_color", "Label", COLOR_TEXT_NORMAL)
	return t


static func _style_buttons(t: Theme) -> void:
	var btn_normal := StyleBoxFlat.new()
	btn_normal.content_margin_left = 14.0
	btn_normal.content_margin_right = 14.0
	btn_normal.content_margin_top = 5.0
	btn_normal.content_margin_bottom = 5.0
	btn_normal.bg_color = COLOR_BG_DARK
	btn_normal.set_border_width_all(1)
	btn_normal.border_color = COLOR_CRIMSON_SOFT
	btn_normal.set_corner_radius_all(2)

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = COLOR_BG_HOVER
	btn_hover.border_color = COLOR_CRIMSON

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = COLOR_BG_PRESSED
	btn_pressed.border_color = COLOR_CRIMSON_BRIGHT

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_color("font_color", "Button", COLOR_TEXT_NORMAL)
	t.set_color("font_hover_color", "Button", COLOR_TEXT_BRIGHT)
	t.set_color("font_focus_color", "Button", COLOR_TEXT_BRIGHT)
	t.set_color("font_pressed_color", "Button", COLOR_CRIMSON_BRIGHT)

	var chk_empty := StyleBoxEmpty.new()
	t.set_stylebox("normal", "CheckButton", chk_empty)
	t.set_stylebox("hover", "CheckButton", chk_empty)
	t.set_stylebox("focus", "CheckButton", chk_empty)
	t.set_stylebox("pressed", "CheckButton", chk_empty)
	t.set_color("font_color", "CheckButton", COLOR_TEXT_NORMAL)
	t.set_color("font_hover_color", "CheckButton", COLOR_TEXT_BRIGHT)
	t.set_color("font_focus_color", "CheckButton", COLOR_TEXT_BRIGHT)
	t.set_color("font_pressed_color", "CheckButton", COLOR_CRIMSON_BRIGHT)


static func _style_option_buttons(t: Theme) -> void:
	var opt_normal := StyleBoxFlat.new()
	opt_normal.content_margin_left = 12.0
	opt_normal.content_margin_right = 12.0
	opt_normal.content_margin_top = 4.0
	opt_normal.content_margin_bottom = 4.0
	opt_normal.bg_color = COLOR_BG_DARK
	opt_normal.set_border_width_all(1)
	opt_normal.border_color = COLOR_CRIMSON_SOFT
	opt_normal.set_corner_radius_all(2)

	var opt_hover := opt_normal.duplicate() as StyleBoxFlat
	opt_hover.bg_color = COLOR_BG_HOVER
	opt_hover.border_color = COLOR_CRIMSON

	t.set_stylebox("normal", "OptionButton", opt_normal)
	t.set_stylebox("hover", "OptionButton", opt_hover)
	t.set_stylebox("focus", "OptionButton", opt_hover)
	t.set_stylebox("pressed", "OptionButton", opt_hover)
	t.set_color("font_color", "OptionButton", COLOR_TEXT_BRIGHT)
	t.set_color("font_hover_color", "OptionButton", COLOR_TEXT_BRIGHT)
	t.set_color("font_focus_color", "OptionButton", COLOR_TEXT_BRIGHT)

	var popup_bg := StyleBoxFlat.new()
	popup_bg.bg_color = Color(0.04, 0.032, 0.036, 0.98)
	popup_bg.set_border_width_all(1)
	popup_bg.border_color = COLOR_CRIMSON
	popup_bg.set_corner_radius_all(2)
	popup_bg.content_margin_top = 4.0
	popup_bg.content_margin_bottom = 4.0

	var popup_hover := StyleBoxFlat.new()
	popup_hover.bg_color = COLOR_BG_HOVER
	popup_hover.border_width_left = 3
	popup_hover.border_color = COLOR_CRIMSON

	t.set_stylebox("panel", "PopupMenu", popup_bg)
	t.set_stylebox("hover", "PopupMenu", popup_hover)
	t.set_color("font_color", "PopupMenu", COLOR_TEXT_NORMAL)
	t.set_color("font_hover_color", "PopupMenu", COLOR_TEXT_BRIGHT)


static func _style_sliders(t: Theme) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12, 0.1, 0.11, 0.92)
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0
	track.set_corner_radius_all(2)

	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.68, 0.1, 0.1, 0.95)
	fill.content_margin_top = 3.0
	fill.content_margin_bottom = 3.0
	fill.set_corner_radius_all(2)

	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = COLOR_CRIMSON_BRIGHT

	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill_hi)


static func _style_separators_and_scroll(t: Theme) -> void:
	var sep := StyleBoxLine.new()
	sep.color = Color(0.55, 0.08, 0.08, 0.36)
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)

	var scroll_bg := StyleBoxFlat.new()
	scroll_bg.bg_color = Color(0.05, 0.04, 0.045, 0.6)
	scroll_bg.content_margin_left = 3.0
	scroll_bg.content_margin_right = 3.0

	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(0.45, 0.08, 0.08, 0.72)
	grabber.set_corner_radius_all(2)

	var grabber_hi := StyleBoxFlat.new()
	grabber_hi.bg_color = COLOR_CRIMSON
	grabber_hi.set_corner_radius_all(2)

	t.set_stylebox("scroll", "VScrollBar", scroll_bg)
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber_hi)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber_hi)
