class_name GameSettings

const SETTINGS_PATH: String = "user://settings.cfg"
const GAMEPAD_SYMBOLS_FONT: FontFile = preload("res://assets/fonts/gamepad_symbols.ttf")
const PROJECT_FONTS: Array[FontFile] = [
	preload("res://assets/fonts/Cinzel-Regular.ttf"),
	preload("res://assets/fonts/CrimsonText-Regular.ttf"),
]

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

const GRAPHICS_PRESET_CUSTOM: int = 4

const GRAPHICS_PRESET_NAMES: Array[String] = [
	"Bajo",
	"Medio",
	"Alto",
	"Ultra",
	"Personalizado"
]

const MSAA_NAMES: Array[String] = [
	"Desactivado",
	"2x",
	"4x",
	"8x"
]

const SHADOW_QUALITY_NAMES: Array[String] = [
	"Baja",
	"Media",
	"Alta",
	"Ultra"
]

const TERRAIN_QUALITY_NAMES: Array[String] = [
	"Bajo",
	"Medio",
	"Alto",
	"Ultra"
]

const FPS_LIMIT_VALUES: Array[int] = [0, 30, 60, 120, 144]

const FPS_LIMIT_NAMES: Array[String] = [
	"Sin límite",
	"30 FPS",
	"60 FPS",
	"120 FPS",
	"144 FPS"
]

const SHADOW_ATLAS_SIZES: Array[int] = [4096, 4096, 8192, 8192]
const SHADOW_FILTER_QUALITIES: Array[RenderingServer.ShadowQuality] = [
	RenderingServer.SHADOW_QUALITY_HARD,
	RenderingServer.SHADOW_QUALITY_SOFT_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
	RenderingServer.SHADOW_QUALITY_SOFT_HIGH
]
const TERRAIN_TESSELLATION_LEVELS: Array[int] = [0, 1, 2, 3]
const TERRAIN_MESH_SIZES: Array[int] = [48, 64, 80, 96]
const MESH_LOD_THRESHOLDS: Array[float] = [4.0, 2.5, 1.5, 1.0]

const GRAPHICS_PRESETS: Array[Dictionary] = [
	{
		"render_scale": 0.75,
		"msaa_index": 0,
		"shadow_quality": 0,
		"terrain_quality": 0,
		"glow_enabled": false,
		"ssao_enabled": false
	},
	{
		"render_scale": 0.85,
		"msaa_index": 1,
		"shadow_quality": 1,
		"terrain_quality": 1,
		"glow_enabled": true,
		"ssao_enabled": false
	},
	{
		"render_scale": 1.0,
		"msaa_index": 1,
		"shadow_quality": 2,
		"terrain_quality": 2,
		"glow_enabled": true,
		"ssao_enabled": false
	},
	{
		"render_scale": 1.0,
		"msaa_index": 2,
		"shadow_quality": 3,
		"terrain_quality": 3,
		"glow_enabled": true,
		"ssao_enabled": true
	}
]

const CONFIGURABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_forward", "label": "Mover Adelante", "default": KEY_W},
	{"action": "move_backward", "label": "Mover Atrás", "default": KEY_S},
	{"action": "move_left", "label": "Mover Izquierda", "default": KEY_A},
	{"action": "move_right", "label": "Mover Derecha", "default": KEY_D},
	{"action": "run", "label": "Correr", "default": KEY_SHIFT},
	{"action": "interact", "label": "Interactuar / Rellenar", "default": KEY_E},
	{"action": "flashlight", "label": "Linterna", "default": KEY_F},
	{"action": "drop_box", "label": "Soltar Caja / Café", "default": KEY_G},
	{"action": "check_watch", "label": "Ver Reloj y Hoja", "default": KEY_TAB},
	{"action": "answer_call", "label": "Contestar Llamada", "default": KEY_C},
]

const CONFIGURABLE_GAMEPAD_ACTIONS: Array[Dictionary] = [
	{"action": "interact", "label": "Interactuar / Rellenar", "default": JOY_BUTTON_A},
	{"action": "run", "label": "Correr", "default": JOY_BUTTON_LEFT_STICK},
	{"action": "flashlight", "label": "Linterna", "default": JOY_BUTTON_Y},
	{"action": "drop_box", "label": "Soltar Caja / Café", "default": JOY_BUTTON_B},
	{"action": "check_watch", "label": "Ver Reloj y Hoja", "default": JOY_BUTTON_BACK},
	{"action": "inspect_watch", "label": "Acercar Reloj / Tomar Café", "default": JOY_BUTTON_LEFT_SHOULDER},
	{"action": "inspect_sheet", "label": "Acercar Hoja de Reglas", "default": JOY_BUTTON_RIGHT_SHOULDER},
	{"action": "answer_call", "label": "Contestar Llamada", "default": JOY_BUTTON_X},
	{"action": "dialogue_advance", "label": "Avanzar Diálogo", "default": JOY_BUTTON_A},
	{"action": "dialogue_skip", "label": "Saltar Diálogo", "default": JOY_BUTTON_B},
]

enum GamepadBrand {
	XBOX,
	PLAYSTATION,
}

const XBOX_BUTTON_LABELS: Dictionary = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "View",
	JOY_BUTTON_GUIDE: "Xbox",
	JOY_BUTTON_START: "Menu",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-Pad ↑",
	JOY_BUTTON_DPAD_DOWN: "D-Pad ↓",
	JOY_BUTTON_DPAD_LEFT: "D-Pad ←",
	JOY_BUTTON_DPAD_RIGHT: "D-Pad →",
}

const PS_BUTTON_LABELS: Dictionary = {
	JOY_BUTTON_A: "✕",
	JOY_BUTTON_B: "○",
	JOY_BUTTON_X: "□",
	JOY_BUTTON_Y: "△",
	JOY_BUTTON_BACK: "Share",
	JOY_BUTTON_GUIDE: "PS",
	JOY_BUTTON_START: "Options",
	JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "L1",
	JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_DPAD_UP: "D-Pad ↑",
	JOY_BUTTON_DPAD_DOWN: "D-Pad ↓",
	JOY_BUTTON_DPAD_LEFT: "D-Pad ←",
	JOY_BUTTON_DPAD_RIGHT: "D-Pad →",
}

static var resolution_index: int = 0
static var window_mode_index: int = 1
static var vsync_enabled: bool = true

static var graphics_preset: int = GraphicsProfiler.QualityTier.HIGH
static var render_scale: float = 1.0
static var msaa_index: int = 1
static var shadow_quality: int = 2
static var terrain_quality: int = 2
static var glow_enabled: bool = true
static var ssao_enabled: bool = true
static var fps_limit_index: int = 0
static var show_fps: bool = false
static var detected_hardware_summary: String = ""

static var master_volume: float = 0.8
static var music_volume: float = 0.8
static var sfx_volume: float = 0.8

static var mouse_sensitivity: float = 0.002
static var gamepad_sensitivity: float = 2.4
static var invert_y: bool = false
static var is_using_gamepad: bool = false
static var gamepad_brand: GamepadBrand = GamepadBrand.XBOX
static var active_gamepad_device: int = 0

static var _is_initialized: bool = false


static func ensure_initialized() -> void:
	if _is_initialized:
		return
	_is_initialized = true
	_install_symbol_font_fallbacks()
	var pads: Array[int] = Input.get_connected_joypads()
	is_using_gamepad = not pads.is_empty()
	if not pads.is_empty():
		active_gamepad_device = pads[0]
		gamepad_brand = _detect_brand_for_device(pads[0])
	if not Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_ensure_custom_actions()
	load_settings()
	apply_all()


static func _install_symbol_font_fallbacks() -> void:
	if GAMEPAD_SYMBOLS_FONT == null:
		return
	_attach_symbol_fallback(ThemeDB.fallback_font)
	for project_font: FontFile in PROJECT_FONTS:
		_attach_symbol_fallback(project_font)


static func _attach_symbol_fallback(target_font: Font) -> void:
	if target_font is FontFile:
		var font_file: FontFile = target_font as FontFile
		var fallbacks: Array[Font] = font_file.fallbacks.duplicate()
		if not fallbacks.has(GAMEPAD_SYMBOLS_FONT):
			fallbacks.insert(0, GAMEPAD_SYMBOLS_FONT)
			font_file.fallbacks = fallbacks
	elif target_font is FontVariation:
		var font_var: FontVariation = target_font as FontVariation
		var fallbacks: Array[Font] = font_var.fallbacks.duplicate()
		if not fallbacks.has(GAMEPAD_SYMBOLS_FONT):
			fallbacks.insert(0, GAMEPAD_SYMBOLS_FONT)
			font_var.fallbacks = fallbacks


static func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected:
		is_using_gamepad = true
		active_gamepad_device = device
		gamepad_brand = _detect_brand_for_device(device)
	else:
		var pads: Array[int] = Input.get_connected_joypads()
		is_using_gamepad = not pads.is_empty()
		if not pads.is_empty():
			active_gamepad_device = pads[0]
			gamepad_brand = _detect_brand_for_device(pads[0])


static func _detect_brand_for_device(device: int) -> GamepadBrand:
	var joy_name: String = Input.get_joy_name(device).to_lower()
	if (
		joy_name.contains("playstation")
		or joy_name.contains("dualshock")
		or joy_name.contains("dualsense")
		or joy_name.contains("sony")
		or joy_name.contains("ps3")
		or joy_name.contains("ps4")
		or joy_name.contains("ps5")
		or joy_name.contains("wireless controller")
	):
		return GamepadBrand.PLAYSTATION
	var info: Dictionary = Input.get_joy_info(device)
	if int(info.get("vendor_id", 0)) == 0x054c:
		return GamepadBrand.PLAYSTATION
	return GamepadBrand.XBOX


static func update_input_device(event: InputEvent) -> bool:
	var prev_gp: bool = is_using_gamepad
	var prev_brand: GamepadBrand = gamepad_brand
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		is_using_gamepad = true
		active_gamepad_device = event.device
		gamepad_brand = _detect_brand_for_device(event.device)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35:
		is_using_gamepad = true
		active_gamepad_device = event.device
		gamepad_brand = _detect_brand_for_device(event.device)
	elif event is InputEventKey and (event as InputEventKey).pressed:
		is_using_gamepad = false
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		is_using_gamepad = false
	return is_using_gamepad != prev_gp or gamepad_brand != prev_brand


static func get_gamepad_button_label(button: JoyButton) -> String:
	var table: Dictionary = PS_BUTTON_LABELS if gamepad_brand == GamepadBrand.PLAYSTATION else XBOX_BUTTON_LABELS
	return String(table.get(button, "Botón " + str(int(button))))


static func get_trigger_pair_label() -> String:
	return "L2 / R2" if gamepad_brand == GamepadBrand.PLAYSTATION else "LT / RT"


static func get_gamepad_brand_name() -> String:
	return "MANDO PLAYSTATION" if gamepad_brand == GamepadBrand.PLAYSTATION else "MANDO XBOX"


static func get_prompt_label(action_name: String) -> String:
	if is_using_gamepad:
		return get_action_gamepad_name(action_name)
	return get_action_key_name(action_name)


static func _ensure_custom_actions() -> void:
	var key_defaults: Dictionary = {
		"drop_box": KEY_G,
		"check_watch": KEY_TAB,
		"answer_call": KEY_C,
		"dialogue_advance": KEY_SPACE,
		"dialogue_skip": KEY_ENTER,
		"inspect_watch": KEY_NONE,
		"inspect_sheet": KEY_NONE,
	}
	for act_name: String in key_defaults.keys():
		if not InputMap.has_action(act_name):
			InputMap.add_action(act_name)
			var def_key: Key = key_defaults[act_name] as Key
			if def_key != KEY_NONE:
				var key_ev := InputEventKey.new()
				key_ev.physical_keycode = def_key
				InputMap.action_add_event(act_name, key_ev)

	_ensure_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_ensure_joy_axis("move_backward", JOY_AXIS_LEFT_Y, 1.0)
	_ensure_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_ensure_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_ensure_joy_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	_ensure_joy_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)
	_ensure_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_ensure_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)
	_ensure_specific_joy_button("ui_up", JOY_BUTTON_DPAD_UP)
	_ensure_specific_joy_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_ensure_specific_joy_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_ensure_specific_joy_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	_ensure_specific_joy_button("ui_accept", JOY_BUTTON_A)
	_ensure_specific_joy_button("ui_cancel", JOY_BUTTON_B)

	for item: Dictionary in CONFIGURABLE_GAMEPAD_ACTIONS:
		var act: String = String(item["action"])
		var def_btn: JoyButton = item["default"] as JoyButton
		if not _action_has_joy_button(act):
			_add_joy_button(act, def_btn)


static func _ensure_specific_joy_button(action_name: String, button: JoyButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton and (ev as InputEventJoypadButton).button_index == button:
			return
	_add_joy_button(action_name, button)


static func _ensure_joy_axis(action_name: String, axis: JoyAxis, axis_value: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name, 0.2)
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadMotion:
			var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
			if jm.axis == axis and signf(jm.axis_value) == signf(axis_value):
				return
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = axis_value
	InputMap.action_add_event(action_name, motion)


static func _action_has_joy_button(action_name: String) -> bool:
	if not InputMap.has_action(action_name):
		return false
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton:
			return true
	return false


static func _add_joy_button(action_name: String, button: JoyButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var btn_ev := InputEventJoypadButton.new()
	btn_ev.button_index = button
	InputMap.action_add_event(action_name, btn_ev)


static func apply_all() -> void:
	apply_video_settings()
	apply_graphics_settings()
	apply_audio_settings()


static func apply_graphics_preset(preset_idx: int) -> void:
	if preset_idx < 0 or preset_idx >= GRAPHICS_PRESETS.size():
		graphics_preset = GRAPHICS_PRESET_CUSTOM
		return
	var preset: Dictionary = GRAPHICS_PRESETS[preset_idx]
	graphics_preset = preset_idx
	render_scale = float(preset["render_scale"])
	msaa_index = int(preset["msaa_index"])
	shadow_quality = int(preset["shadow_quality"])
	terrain_quality = int(preset["terrain_quality"])
	glow_enabled = bool(preset["glow_enabled"])
	ssao_enabled = bool(preset["ssao_enabled"])


static func detect_and_apply_optimal_graphics() -> Dictionary:
	var profile: Dictionary = GraphicsProfiler.detect_hardware_profile()
	detected_hardware_summary = String(profile["summary"])
	apply_graphics_preset(int(profile["tier"]))
	return profile


static func get_hardware_summary() -> String:
	if detected_hardware_summary.is_empty():
		var profile: Dictionary = GraphicsProfiler.detect_hardware_profile()
		detected_hardware_summary = String(profile["summary"])
	return detected_hardware_summary


static func apply_graphics_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return

	var fps_idx: int = clampi(fps_limit_index, 0, FPS_LIMIT_VALUES.size() - 1)
	Engine.max_fps = FPS_LIMIT_VALUES[fps_idx]

	var shadow_idx: int = clampi(shadow_quality, 0, SHADOW_ATLAS_SIZES.size() - 1)
	var atlas_size: int = SHADOW_ATLAS_SIZES[shadow_idx]
	var filter_quality: RenderingServer.ShadowQuality = SHADOW_FILTER_QUALITIES[shadow_idx]
	RenderingServer.positional_soft_shadow_filter_set_quality(filter_quality)
	RenderingServer.directional_soft_shadow_filter_set_quality(filter_quality)
	RenderingServer.directional_shadow_atlas_set_size(atlas_size, true)

	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not tree:
		return

	var root_vp: Viewport = tree.root
	if root_vp:
		root_vp.scaling_3d_scale = clampf(render_scale, 0.5, 1.0)
		root_vp.msaa_3d = clampi(msaa_index, 0, 3) as Viewport.MSAA
		root_vp.use_debanding = true
		root_vp.positional_shadow_atlas_size = atlas_size
		root_vp.positional_shadow_atlas_16_bits = false
		root_vp.anisotropic_filtering_level = clampi(shadow_idx, 0, 3) as Viewport.AnisotropicFiltering
		var lod_idx: int = clampi(graphics_preset, 0, MESH_LOD_THRESHOLDS.size() - 1) if graphics_preset < GRAPHICS_PRESET_CUSTOM else shadow_idx
		root_vp.mesh_lod_threshold = MESH_LOD_THRESHOLDS[lod_idx]

	var scene: Node = tree.current_scene
	if scene:
		_apply_scene_graphics(scene)

	apply_fps_overlay()


static func apply_fps_overlay() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if not tree or not tree.root:
		return

	var overlay: FpsOverlay = tree.root.get_node_or_null("FpsOverlay") as FpsOverlay
	if show_fps:
		if overlay == null:
			overlay = FpsOverlay.new()
			tree.root.add_child.call_deferred(overlay)
		overlay.visible = true
	elif overlay != null:
		overlay.visible = false


static func _apply_scene_graphics(root_node: Node) -> void:
	var terrain_idx: int = clampi(terrain_quality, 0, TERRAIN_TESSELLATION_LEVELS.size() - 1)
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is WorldEnvironment:
			var env: Environment = (node as WorldEnvironment).environment
			if env:
				env.glow_enabled = glow_enabled
				env.ssao_enabled = ssao_enabled
		elif node.is_class("Terrain3D"):
			node.set("tessellation_level", TERRAIN_TESSELLATION_LEVELS[terrain_idx])
			node.set("mesh_size", TERRAIN_MESH_SIZES[terrain_idx])
		for child: Node in node.get_children():
			stack.append(child)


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
				var screen_idx: int = DisplayServer.window_get_current_screen()
				var screen_pos: Vector2i = DisplayServer.screen_get_position(screen_idx)
				var screen_size: Vector2i = DisplayServer.screen_get_size(screen_idx)
				var diff: Vector2i = screen_size - res
				var win_pos: Vector2i = screen_pos + Vector2i(int(diff.x * 0.5), int(diff.y * 0.5))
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
		for ev: InputEvent in InputMap.action_get_events(action_name):
			if ev is InputEventKey:
				InputMap.action_erase_event(action_name, ev)

	var ev := InputEventKey.new()
	ev.physical_keycode = new_keycode
	InputMap.action_add_event(action_name, ev)


static func get_action_gamepad_name(action_name: String) -> String:
	_ensure_custom_actions()
	if not InputMap.has_action(action_name):
		return "Sin asignar"
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton:
			var btn_idx: JoyButton = (ev as InputEventJoypadButton).button_index
			return get_gamepad_button_label(btn_idx)
	return "Sin asignar"


static func set_action_gamepad_button(action_name: String, new_button: JoyButton) -> void:
	_ensure_custom_actions()
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	else:
		for ev: InputEvent in InputMap.action_get_events(action_name):
			if ev is InputEventJoypadButton:
				InputMap.action_erase_event(action_name, ev)
	_add_joy_button(action_name, new_button)


static func reset_to_defaults() -> void:
	resolution_index = 0
	window_mode_index = 1
	vsync_enabled = true

	detect_and_apply_optimal_graphics()
	fps_limit_index = 0
	show_fps = false

	master_volume = 0.8
	music_volume = 0.8
	sfx_volume = 0.8

	mouse_sensitivity = 0.002
	gamepad_sensitivity = 2.4
	invert_y = false

	for item: Dictionary in CONFIGURABLE_ACTIONS:
		set_action_key(String(item["action"]), item["default"] as Key)
	for gp_item: Dictionary in CONFIGURABLE_GAMEPAD_ACTIONS:
		set_action_gamepad_button(String(gp_item["action"]), gp_item["default"] as JoyButton)

	save_settings()
	apply_all()


static func save_settings() -> void:
	var config := ConfigFile.new()

	config.set_value("video", "resolution_index", resolution_index)
	config.set_value("video", "window_mode_index", window_mode_index)
	config.set_value("video", "vsync_enabled", vsync_enabled)

	config.set_value("graphics", "preset", graphics_preset)
	config.set_value("graphics", "render_scale", render_scale)
	config.set_value("graphics", "msaa_index", msaa_index)
	config.set_value("graphics", "shadow_quality", shadow_quality)
	config.set_value("graphics", "terrain_quality", terrain_quality)
	config.set_value("graphics", "glow_enabled", glow_enabled)
	config.set_value("graphics", "ssao_enabled", ssao_enabled)
	config.set_value("graphics", "fps_limit_index", fps_limit_index)
	config.set_value("graphics", "show_fps", show_fps)

	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)

	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("controls", "gamepad_sensitivity", gamepad_sensitivity)
	config.set_value("controls", "invert_y", invert_y)

	for item: Dictionary in CONFIGURABLE_ACTIONS:
		var act: String = String(item["action"])
		var events: Array[InputEvent] = InputMap.action_get_events(act)
		for ev: InputEvent in events:
			if ev is InputEventKey:
				var code: int = int(ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode)
				config.set_value("keybindings", act, code)
				break

	for gp_item: Dictionary in CONFIGURABLE_GAMEPAD_ACTIONS:
		var gp_act: String = String(gp_item["action"])
		for ev: InputEvent in InputMap.action_get_events(gp_act):
			if ev is InputEventJoypadButton:
				config.set_value("gamepad_bindings", gp_act, int((ev as InputEventJoypadButton).button_index))
				break

	config.save(SETTINGS_PATH)


static func load_settings() -> void:
	_ensure_custom_actions()
	var config := ConfigFile.new()
	var err: Error = config.load(SETTINGS_PATH)
	if err != OK:
		detect_and_apply_optimal_graphics()
		return

	resolution_index = int(config.get_value("video", "resolution_index", 0))
	resolution_index = clampi(resolution_index, 0, RESOLUTIONS.size() - 1)

	window_mode_index = int(config.get_value("video", "window_mode_index", 1))
	window_mode_index = clampi(window_mode_index, 0, WINDOW_MODES.size() - 1)

	vsync_enabled = bool(config.get_value("video", "vsync_enabled", true))

	if config.has_section("graphics"):
		graphics_preset = clampi(int(config.get_value("graphics", "preset", GraphicsProfiler.QualityTier.HIGH)), 0, GRAPHICS_PRESET_CUSTOM)
		render_scale = clampf(float(config.get_value("graphics", "render_scale", 1.0)), 0.5, 1.0)
		msaa_index = clampi(int(config.get_value("graphics", "msaa_index", 1)), 0, MSAA_NAMES.size() - 1)
		shadow_quality = clampi(int(config.get_value("graphics", "shadow_quality", 2)), 0, SHADOW_QUALITY_NAMES.size() - 1)
		terrain_quality = clampi(int(config.get_value("graphics", "terrain_quality", 2)), 0, TERRAIN_QUALITY_NAMES.size() - 1)
		glow_enabled = bool(config.get_value("graphics", "glow_enabled", true))
		ssao_enabled = bool(config.get_value("graphics", "ssao_enabled", true))
		fps_limit_index = clampi(int(config.get_value("graphics", "fps_limit_index", 0)), 0, FPS_LIMIT_VALUES.size() - 1)
		show_fps = bool(config.get_value("graphics", "show_fps", false))
	else:
		detect_and_apply_optimal_graphics()

	master_volume = float(config.get_value("audio", "master_volume", 0.8))
	music_volume = float(config.get_value("audio", "music_volume", 0.8))
	sfx_volume = float(config.get_value("audio", "sfx_volume", 0.8))

	mouse_sensitivity = float(config.get_value("controls", "mouse_sensitivity", 0.002))
	gamepad_sensitivity = float(config.get_value("controls", "gamepad_sensitivity", 2.4))
	invert_y = bool(config.get_value("controls", "invert_y", false))

	for item: Dictionary in CONFIGURABLE_ACTIONS:
		var act: String = String(item["action"])
		if config.has_section_key("keybindings", act):
			var code_val: int = int(config.get_value("keybindings", act, item["default"]))
			set_action_key(act, code_val as Key)

	for gp_item: Dictionary in CONFIGURABLE_GAMEPAD_ACTIONS:
		var gp_act: String = String(gp_item["action"])
		if config.has_section_key("gamepad_bindings", gp_act):
			var btn_val: int = int(config.get_value("gamepad_bindings", gp_act, gp_item["default"]))
			set_action_gamepad_button(gp_act, btn_val as JoyButton)
