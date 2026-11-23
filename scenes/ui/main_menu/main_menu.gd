extends Control

const STORE_ENTRANCE_REVEAL_DURATION: float = 3.5
const WHISPER_LINES: Array[String] = [
	"«No abras la puerta después de medianoche.»",
	"«Si el gerente vuelve a llamar... no contestes.»",
	"«Algo baja de los cerros cuando se apagan las luces.»",
	"«Nunca dejes correr el agua del baño.»",
]

@onready var sfx_navigation: AudioStreamPlayer = $SfxNavigation
@onready var sfx_click: AudioStreamPlayer = $SfxClick
@onready var menu_column: VBoxContainer = $MarginContainerMenu/VBoxContainerMenu
@onready var btn_container: VBoxContainer = $MarginContainerMenu/VBoxContainerMenu/VBoxContainerButtons
@onready var btn_settings: Button = $MarginContainerMenu/VBoxContainerMenu/VBoxContainerButtons/BtnSettings
@onready var label_title: Label = $MarginContainerMenu/VBoxContainerMenu/TitleBlock/LabelTitle
@onready var rec_dot: ColorRect = $CornerOverlay/VBoxCorners/TopBar/RecRow/RecDot
@onready var label_cam_time: Label = $CornerOverlay/VBoxCorners/TopBar/LabelCamTime
@onready var label_whisper: Label = $CornerOverlay/VBoxCorners/BottomBar/LabelWhisper
@onready var label_version: Label = $CornerOverlay/VBoxCorners/BottomBar/LabelVersion
@onready var overlay_shader: ColorRect = $OverlayShader
@onready var settings_menu: SettingsMenu = get_node_or_null("SettingsMenu")

var _rng := RandomNumberGenerator.new()
var _elapsed: float = 0.0
var _flicker_timer: float = 4.5
var _glitch_strength: float = 0.0


func _ready() -> void:
	_rng.randomize()
	GameSettings.ensure_initialized()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	UISoundHelper.bind_buttons(btn_container, sfx_navigation, sfx_click)

	if btn_settings:
		btn_settings.pressed.connect(_on_btn_settings_pressed)

	if settings_menu:
		settings_menu.back_requested.connect(_on_settings_back)

	if label_whisper and not WHISPER_LINES.is_empty():
		label_whisper.text = WHISPER_LINES[_rng.randi() % WHISPER_LINES.size()]

	_play_intro_fade()
	_update_controller_badge()
	_focus_first_button.call_deferred()


func _input(event: InputEvent) -> void:
	if GameSettings.update_input_device(event):
		_update_controller_badge()
	if settings_menu and settings_menu.visible:
		return
	var is_gamepad_nav: bool = (
		(event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
		or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4)
	)
	if is_gamepad_nav and get_viewport().gui_get_focus_owner() == null:
		_focus_first_button()


func _focus_first_button() -> void:
	if btn_container == null:
		return
	for node: Node in btn_container.get_children():
		if node is Button:
			(node as Button).grab_focus()
			return


func _update_controller_badge() -> void:
	if label_version == null:
		return
	if GameSettings.is_using_gamepad:
		var accept_icon: String = GameSettings.get_gamepad_button_label(JOY_BUTTON_A)
		label_version.text = "%s  ·  [%s] Seleccionar" % [GameSettings.get_gamepad_brand_name(), accept_icon]
	else:
		label_version.text = "BORVIA  ·  TURNO 00:00 — 06:00"


func _process(delta: float) -> void:
	_elapsed += delta
	_update_cam_hud()
	_update_horror_flicker(delta)


func _play_intro_fade() -> void:
	if menu_column == null:
		return
	menu_column.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(menu_column, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _update_cam_hud() -> void:
	if rec_dot:
		rec_dot.modulate.a = 0.25 + 0.75 * absf(sin(_elapsed * 2.2))
	if label_cam_time:
		var total_secs: int = int(_elapsed)
		var mins: int = int(_elapsed / 60.0) % 60
		var secs: int = total_secs % 60
		label_cam_time.text = "00:%02d:%02d  ·  TURNO NOCHE" % [mins, secs]


func _update_horror_flicker(delta: float) -> void:
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_flicker_timer = _rng.randf_range(4.5, 10.5)
		_glitch_strength = _rng.randf_range(0.55, 1.0)
		_flicker_title()

	if _glitch_strength > 0.0:
		_glitch_strength = maxf(0.0, _glitch_strength - delta * 4.5)
		var mat: ShaderMaterial = overlay_shader.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("glitch_amount", _glitch_strength)


func _flicker_title() -> void:
	if label_title == null:
		return
	var tween: Tween = create_tween()
	tween.tween_property(label_title, "modulate:a", 0.35, 0.04)
	tween.tween_property(label_title, "modulate:a", 0.95, 0.05)
	tween.tween_property(label_title, "modulate:a", 0.2, 0.04)
	tween.tween_property(label_title, "modulate:a", 1.0, 0.08)


func _on_btn_settings_pressed() -> void:
	if settings_menu:
		settings_menu.open()


func _on_settings_back() -> void:
	if btn_settings:
		btn_settings.grab_focus()


func _on_btn_play_pressed() -> void:
	AudioManager.enter_store()
	SceneManager.transition_to_scene(
		"res://scenes/levels/oxxo_level/oxxo_level.tscn",
		AudioManager.play_store_entrance_door,
		STORE_ENTRANCE_REVEAL_DURATION
	)


func _on_btn_exit_pressed() -> void:
	get_tree().quit()
