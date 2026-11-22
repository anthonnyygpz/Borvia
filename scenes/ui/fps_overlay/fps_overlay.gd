class_name FpsOverlay
extends CanvasLayer

const UPDATE_INTERVAL: float = 0.25
const FPS_GOOD_THRESHOLD: int = 55
const FPS_WARN_THRESHOLD: int = 30

var _label: Label = null
var _elapsed: float = 0.0
var _frames: int = 0


func _ready() -> void:
	name = "FpsOverlay"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.name = "PanelFps"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = Vector2(14.0, 14.0)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.04, 0.06, 0.72)
	style.border_width_left = 2
	style.border_color = Color(0.85, 0.15, 0.15, 0.85)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.corner_radius_bottom_left = 4
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	panel.add_theme_stylebox_override("panel", style)

	_label = Label.new()
	_label.name = "LabelFps"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 16)
	_label.text = "FPS: --"
	panel.add_child(_label)
	add_child(panel)


func _process(delta: float) -> void:
	if not visible or _label == null:
		return

	_elapsed += delta
	_frames += 1
	if _elapsed < UPDATE_INTERVAL:
		return

	var real_fps: int = int(roundf(float(_frames) / _elapsed))
	var frame_ms: float = (_elapsed / float(_frames)) * 1000.0
	_elapsed = 0.0
	_frames = 0

	_label.text = "FPS: %d  (%.1f ms)" % [real_fps, frame_ms]
	if real_fps >= FPS_GOOD_THRESHOLD:
		_label.add_theme_color_override("font_color", Color(0.82, 0.96, 0.84, 1.0))
	elif real_fps >= FPS_WARN_THRESHOLD:
		_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	else:
		_label.add_theme_color_override("font_color", Color(0.98, 0.35, 0.35, 1.0))
