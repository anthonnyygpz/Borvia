class_name GameSettings

const SETTINGS_PATH: String = "user://settings.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(1600, 900),
	Vector2i(1366, 768),
	Vector2i(1280, 720)
]

const RESOLUTION_NAMES: Array[String] = [
	"1920 x 1080 (FHD)",
	"1600 x 900",
	"1366 x 768",
	"1280 x 720 (HD)"
]

const WINDOW_MODES: Array[DisplayServer.WindowMode] = [
	DisplayServer.WINDOW_MODE_FULLSCREEN,
	DisplayServer.WINDOW_MODE_WINDOWED,
	DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
]

const WINDOW_MODE_NAMES: Array[String] = [
	"Pantalla Completa",
	"Ventana",
	"Pantalla Completa Exclusiva"
]

const CONFIGURABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_forward", "label": "Mover Adelante", "default": KEY_W},
	{"action": "move_backward", "label": "Mover Atrás", "default": KEY_S},
	{"action": "move_left", "label": "Mover Izquierda", "default": KEY_A},
	{"action": "move_right", "label": "Mover Derecha", "default": KEY_D},
	{"action": "run", "label": "Correr", "default": KEY_SHIFT},
	{"action": "interact", "label": "Interactuar / Rellenar", "default": KEY_E},
	{"action": "flashlight", "label": "Linterna", "default": KEY_F},
	{"action": "drop_box", "label": "Soltar Caja", "default": KEY_G}
]

static var resolution_index: int = 0
static var window_mode_index: int = 1
static var vsync_enabled: bool = true

static var master_volume: float = 0.8
static var music_volume: float = 0.8
static var sfx_volume: float = 0.8

static var mouse_sensitivity: float = 0.002
static var invert_y: bool = false

static var _is_initialized: bool = false


static func ensure_initialized() -> void:
	if _is_initialized:
		return
	_is_initialized = true
	_ensure_custom_actions()
	load_settings()
	apply_all()


static func _ensure_custom_actions() -> void:
	if not InputMap.has_action("drop_box"):
		InputMap.add_action("drop_box")
		var key_ev := InputEventKey.new()
		key_ev.physical_keycode = KEY_G
		InputMap.action_add_event("drop_box", key_ev)


static func apply_all() -> void:
	apply_video_settings()
	apply_audio_settings()


static func apply_video_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return

	if window_mode_index >= 0 and window_mode_index < WINDOW_MODES.size():
		var mode: DisplayServer.WindowMode = WINDOW_MODES[window_mode_index]
		DisplayServer.window_set_mode(mode)

		if mode == DisplayServer.WINDOW_MODE_WINDOWED:
			if resolution_index >= 0 and resolution_index < RESOLUTIONS.size():
				var res: Vector2i = RESOLUTIONS[resolution_index]
				DisplayServer.window_set_size(res)
				var screen_size: Vector2i = DisplayServer.screen_get_size()
				var diff: Vector2i = screen_size - res
				var win_pos: Vector2i = Vector2i(int(diff.x * 0.5), int(diff.y * 0.5))
				DisplayServer.window_set_position(win_pos)

	var vsync_mode: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	)
	DisplayServer.window_set_vsync_mode(vsync_mode)


static func apply_audio_settings() -> void:
	set_bus_volume("Master", master_volume)
	set_bus_volume("Music", music_volume)
	set_bus_volume("SFX", sfx_volume)


static func set_bus_volume(bus_name: String, linear_val: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return

	if linear_val <= 0.001:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(clampf(linear_val, 0.001, 1.0)))


static func get_action_key_name(action_name: String) -> String:
	_ensure_custom_actions()
	if not InputMap.has_action(action_name):
		return "Sin asignar"

	var events: Array[InputEvent] = InputMap.action_get_events(action_name)
	for ev in events:
		if ev is InputEventKey:
			var code: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
			return OS.get_keycode_string(code)
	return "Sin asignar"


static func set_action_key(action_name: String, new_keycode: Key) -> void:
	_ensure_custom_actions()
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	else:
		InputMap.action_erase_events(action_name)

	var ev := InputEventKey.new()
	ev.physical_keycode = new_keycode
	InputMap.action_add_event(action_name, ev)


static func reset_to_defaults() -> void:
	resolution_index = 0
	window_mode_index = 1
	vsync_enabled = true

	master_volume = 0.8
	music_volume = 0.8
	sfx_volume = 0.8

	mouse_sensitivity = 0.002
	invert_y = false

	for item in CONFIGURABLE_ACTIONS:
		set_action_key(item["action"], item["default"])

	save_settings()
	apply_all()


static func save_settings() -> void:
	var config := ConfigFile.new()

	config.set_value("video", "resolution_index", resolution_index)
	config.set_value("video", "window_mode_index", window_mode_index)
	config.set_value("video", "vsync_enabled", vsync_enabled)

	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)

	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("controls", "invert_y", invert_y)

	for item in CONFIGURABLE_ACTIONS:
		var act: String = item["action"]
		var events: Array[InputEvent] = InputMap.action_get_events(act)
		for ev in events:
			if ev is InputEventKey:
				var code: int = int(ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode)
				config.set_value("keybindings", act, code)
				break

	config.save(SETTINGS_PATH)


static func load_settings() -> void:
	_ensure_custom_actions()
	var config := ConfigFile.new()
	var err: Error = config.load(SETTINGS_PATH)
	if err != OK:
		return

	resolution_index = int(config.get_value("video", "resolution_index", 0))
	resolution_index = clampi(resolution_index, 0, RESOLUTIONS.size() - 1)

	window_mode_index = int(config.get_value("video", "window_mode_index", 1))
	window_mode_index = clampi(window_mode_index, 0, WINDOW_MODES.size() - 1)

	vsync_enabled = bool(config.get_value("video", "vsync_enabled", true))

	master_volume = float(config.get_value("audio", "master_volume", 0.8))
	music_volume = float(config.get_value("audio", "music_volume", 0.8))
	sfx_volume = float(config.get_value("audio", "sfx_volume", 0.8))

	mouse_sensitivity = float(config.get_value("controls", "mouse_sensitivity", 0.002))
	invert_y = bool(config.get_value("controls", "invert_y", false))

	for item in CONFIGURABLE_ACTIONS:
		var act: String = item["action"]
		if config.has_section_key("keybindings", act):
			var code_val: int = int(config.get_value("keybindings", act, item["default"]))
			set_action_key(act, code_val as Key)
