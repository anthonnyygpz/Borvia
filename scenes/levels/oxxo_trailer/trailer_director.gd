class_name TrailerDirector
extends Node3D

const LETTERBOX_HEIGHT: float = 96.0

@export var font_title: FontFile
@export var font_subtitle: FontFile
@export var sfx_ambient: AudioStream
@export var sfx_whispers: AudioStream
@export var sfx_flicker: AudioStream
@export var sfx_jumpscare: AudioStream
@export var sfx_door_slam: AudioStream

var _camera: Camera3D = null
var _fade_rect: ColorRect = null
var _label_title: Label = null
var _label_sub: Label = null
var _label_big_title: Label = null
var _label_tagline: Label = null
var _audio_ambient: AudioStreamPlayer = null
var _audio_whispers: AudioStreamPlayer = null
var _audio_sfx: AudioStreamPlayer = null
var _strobe_light: OmniLight3D = null
var _trailer_nahual: Node3D = null

var _shot_tween: Tween = null
var _drift_time: float = 0.0
var _base_cam_pos: Vector3 = Vector3.ZERO
var _cam_look_target: Vector3 = Vector3.ZERO
var _use_look_target: bool = false
var _is_running: bool = false


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	_disable_gameplay_nodes()
	_setup_camera()
	_setup_cinema_ui()
	_setup_audio()
	_setup_trailer_nahual()
	call_deferred("_start_trailer")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_R:
				_start_trailer()
			elif key_ev.keycode == KEY_ESCAPE:
				get_tree().quit()


func _process(delta: float) -> void:
	_drift_time += delta
	if _camera and _is_running:
		var sway := Vector3(
			sin(_drift_time * 0.9) * 0.018,
			cos(_drift_time * 1.25) * 0.012,
			0.0
		)
		_camera.global_position = _base_cam_pos + sway
		if _use_look_target:
			_camera.look_at(_cam_look_target, Vector3.UP)


func _disable_gameplay_nodes() -> void:
	var to_hide: Array[String] = [
		"Player",
		"PauseMenu",
		"HorrorHUD",
		"PhoneDialogue",
		"DevEventMenu",
		"UI",
		"Buyer",
	]
	for node_name: String in to_hide:
		var n: Node = get_node_or_null(node_name)
		if n == null:
			continue
		n.process_mode = Node.PROCESS_MODE_DISABLED
		if n is CanvasLayer:
			(n as CanvasLayer).visible = false
		elif n is Node3D:
			(n as Node3D).visible = false

	var events_to_stop: Array[String] = [
		"StalkerFootstepsEvent",
		"BathroomWaterEvent",
		"StorageDoorSlamEvent",
		"StoreRulesEvents",
		"OrderManager",
	]
	for ev_name: String in events_to_stop:
		var ev: Node = get_node_or_null(ev_name)
		if ev:
			ev.process_mode = Node.PROCESS_MODE_DISABLED


func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "TrailerCamera"
	_camera.fov = 52.0
	_camera.near = 0.05
	_camera.far = 400.0
	_camera.current = true
	add_child(_camera)


func _setup_cinema_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "TrailerCinemaLayer"
	canvas.layer = 120
	add_child(canvas)

	var top_bar := ColorRect.new()
	top_bar.name = "LetterboxTop"
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = LETTERBOX_HEIGHT
	top_bar.color = Color.BLACK
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(top_bar)

	var bottom_bar := ColorRect.new()
	bottom_bar.name = "LetterboxBottom"
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.offset_top = -LETTERBOX_HEIGHT
	bottom_bar.color = Color.BLACK
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(bottom_bar)

	_label_sub = Label.new()
	_label_sub.name = "TrailerSubtitle"
	_label_sub.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_label_sub.offset_top = -LETTERBOX_HEIGHT + 18.0
	_label_sub.offset_bottom = -18.0
	_label_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label_sub.modulate.a = 0.0
	if font_subtitle:
		_label_sub.add_theme_font_override("font", font_subtitle)
	_label_sub.add_theme_font_size_override("font_size", 28)
	_label_sub.add_theme_color_override("font_color", Color(0.92, 0.89, 0.84))
	canvas.add_child(_label_sub)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeOverlay"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_fade_rect)

	var title_box := VBoxContainer.new()
	title_box.name = "EndTitleBox"
	title_box.set_anchors_preset(Control.PRESET_CENTER)
	title_box.offset_left = -460.0
	title_box.offset_top = -120.0
	title_box.offset_right = 460.0
	title_box.offset_bottom = 120.0
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 18)
	canvas.add_child(title_box)

	_label_big_title = Label.new()
	_label_big_title.name = "MainTitle"
	_label_big_title.text = "B O R V I A"
	_label_big_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_big_title.modulate.a = 0.0
	if font_title:
		_label_big_title.add_theme_font_override("font", font_title)
	_label_big_title.add_theme_font_size_override("font_size", 96)
	_label_big_title.add_theme_color_override("font_color", Color(0.95, 0.92, 0.88))
	title_box.add_child(_label_big_title)

	_label_tagline = Label.new()
	_label_tagline.name = "Tagline"
	_label_tagline.text = "SOBREVIVE HASTA LAS 6:00 AM"
	_label_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_tagline.modulate.a = 0.0
	if font_subtitle:
		_label_tagline.add_theme_font_override("font", font_subtitle)
	_label_tagline.add_theme_font_size_override("font_size", 28)
	_label_tagline.add_theme_color_override("font_color", Color(0.85, 0.18, 0.16))
	title_box.add_child(_label_tagline)


func _setup_audio() -> void:
	_audio_ambient = AudioStreamPlayer.new()
	_audio_ambient.name = "TrailerAmbient"
	_audio_ambient.stream = sfx_ambient
	_audio_ambient.volume_db = -8.0
	_audio_ambient.bus = &"Music"
	add_child(_audio_ambient)

	_audio_whispers = AudioStreamPlayer.new()
	_audio_whispers.name = "TrailerWhispers"
	_audio_whispers.stream = sfx_whispers
	_audio_whispers.volume_db = -24.0
	_audio_whispers.bus = &"SFX"
	add_child(_audio_whispers)

	_audio_sfx = AudioStreamPlayer.new()
	_audio_sfx.name = "TrailerSfx"
	_audio_sfx.volume_db = 0.0
	_audio_sfx.bus = &"SFX"
	add_child(_audio_sfx)


func _setup_trailer_nahual() -> void:
	_trailer_nahual = get_node_or_null("TrailerNahual") as Node3D
	if _trailer_nahual:
		_trailer_nahual.visible = false
		_trailer_nahual.process_mode = Node.PROCESS_MODE_DISABLED

	_strobe_light = OmniLight3D.new()
	_strobe_light.name = "TrailerStrobeLight"
	_strobe_light.light_color = Color(0.95, 0.85, 0.82)
	_strobe_light.light_energy = 0.0
	_strobe_light.omni_range = 7.5
	_strobe_light.global_position = Vector3(597.5, 103.5, 347.5)
	add_child(_strobe_light)


func _set_all_lights_on(on: bool) -> void:
	var panels_root: Node = get_node_or_null("Arquitecture/LigthPanels")
	if panels_root == null:
		return
	for child: Node in panels_root.get_children():
		if child is LightPanel:
			(child as LightPanel).set_forced_off(not on, false)


func _set_hallway_lights_off(off: bool) -> void:
	for panel_name: String in ["LigthPanelAisleAisle", "LigthPanelAisle2", "LightPanelBathroom"]:
		var lp: LightPanel = get_node_or_null("Arquitecture/LigthPanels/" + panel_name) as LightPanel
		if lp:
			lp.set_forced_off(off, true)


func _start_trailer() -> void:
	if _shot_tween and _shot_tween.is_valid():
		_shot_tween.kill()
	_is_running = true
	_fade_rect.color.a = 1.0
	_label_sub.modulate.a = 0.0
	_label_big_title.modulate.a = 0.0
	_label_tagline.modulate.a = 0.0
	_strobe_light.light_energy = 0.0
	if _trailer_nahual:
		_trailer_nahual.visible = false

	_set_all_lights_on(true)

	var open_sign: OpenSign = get_node_or_null("Props/OpenSign") as OpenSign
	if open_sign:
		open_sign.open_store()

	var pos: PosTerminal = get_node_or_null("Props/PosTerminal") as PosTerminal
	if pos:
		pos.set_anomalous(true)

	var coffee: CoffeeMachine = get_node_or_null("Props/CoffeeMachine") as CoffeeMachine
	if coffee:
		coffee.start_haunted_brew(30.0)

	if _audio_ambient and _audio_ambient.playing:
		_audio_ambient.stop()
	if _audio_whispers:
		_audio_whispers.stop()

	_run_sequence()


func _run_sequence() -> void:
	# SHOT 1: Exterior establishing shot toward the illuminated Oxxo at night (0 - 6s)
	await _play_shot(
		Vector3(601.4, 103.1, 360.8),
		Vector3(600.4, 102.9, 355.6),
		Vector3(600.5, 102.7, 352.5),
		52.0, 48.0, 5.8,
		"TURNO NOCTURNO  —  12:00 AM",
		true, true
	)

	# SHOT 2: Slow interior aisle glide through stocked shelves & flickering lights (6 - 12s)
	_trigger_light_flicker()
	await _play_shot(
		Vector3(594.0, 102.95, 351.2),
		Vector3(600.8, 102.9, 346.6),
		Vector3(602.5, 102.6, 344.2),
		52.0, 50.0, 5.8,
		"EL GERENTE DIJO QUE SERÍA UNA NOCHE TRANQUILA...",
		true, true
	)

	# SHOT 3: Checkout counter close-up — anomalous POS & handwritten RulesNote (12 - 17.5s)
	await _play_shot(
		Vector3(602.4, 103.35, 348.55),
		Vector3(603.45, 103.15, 348.75),
		Vector3(603.55, 102.62, 349.28),
		44.0, 38.0, 5.5,
		"PERO ALGUIEN DEJÓ UNA NOTA DETRÁS DE LA CAJA.",
		true, true
	)

	# SHOT 4: Dark bathroom hallway — lights cut out + rising whispers (17.5 - 23.5s)
	if _audio_whispers and _audio_whispers.stream:
		_audio_whispers.volume_db = -18.0
		_audio_whispers.play()
		var wt: Tween = create_tween()
		wt.tween_property(_audio_whispers, "volume_db", 1.0, 4.5)
	get_tree().create_timer(2.3).timeout.connect(func() -> void:
		_set_hallway_lights_off(true)
		_play_sfx(sfx_flicker, 0.85, -2.0)
	)
	await _play_shot(
		Vector3(592.3, 102.85, 341.35),
		Vector3(599.2, 102.85, 341.35),
		Vector3(603.6, 102.6, 341.35),
		54.0, 50.0, 5.8,
		"SI SE APAGA LA LUZ... NO MIRES ATRÁS.",
		true, true
	)

	# SHOT 5: Looking out DoubleDoor — slow zoom up to the Nahual's red eyes on the mountain (23.5 - 29.5s)
	await _play_shot(
		Vector3(600.5, 102.95, 351.85),
		Vector3(600.5, 102.95, 352.35),
		Vector3(602.0, 121.8, 392.0),
		50.0, 22.0, 5.8,
		"ALGO TE OBSERVA DESDE LA MONTAÑA.",
		true, true
	)

	# SHOT 6: Strobe flash reveal of the Nahual inside the store + jumpscare cut to black (29.5 - 32.0s)
	if _audio_whispers:
		_audio_whispers.stop()
	_set_all_lights_on(false)
	if _trailer_nahual:
		_trailer_nahual.visible = true
		_trailer_nahual.global_position = Vector3(597.5, 101.45, 346.4)
		_trailer_nahual.look_at(Vector3(597.5, 101.45, 349.5), Vector3.UP)
	_base_cam_pos = Vector3(597.5, 102.95, 348.7)
	_cam_look_target = Vector3(597.5, 103.15, 346.4)
	_use_look_target = true
	_camera.fov = 38.0
	_fade_rect.color.a = 0.0
	_label_sub.modulate.a = 0.0

	_play_sfx(sfx_jumpscare, 0.95, 4.0)
	var flash: Tween = create_tween()
	flash.tween_property(_strobe_light, "light_energy", 5.5, 0.08)
	flash.tween_property(_strobe_light, "light_energy", 0.3, 0.14)
	flash.tween_property(_strobe_light, "light_energy", 7.0, 0.1)
	flash.tween_property(self, "_base_cam_pos", Vector3(597.5, 103.05, 347.55), 0.75).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(1.15).timeout

	# HARD CUT TO BLACK + TITLE CARD
	_strobe_light.light_energy = 0.0
	_fade_rect.color.a = 1.0
	if _trailer_nahual:
		_trailer_nahual.visible = false
	_play_sfx(sfx_door_slam, 0.65, -2.0)

	await get_tree().create_timer(0.8).timeout
	var title_tw: Tween = create_tween()
	title_tw.tween_property(_label_big_title, "modulate:a", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	title_tw.tween_property(_label_tagline, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	await title_tw.finished


func _play_shot(
	start_pos: Vector3,
	end_pos: Vector3,
	look_at_pos: Vector3,
	start_fov: float,
	end_fov: float,
	duration: float,
	subtitle: String,
	fade_in: bool,
	fade_out: bool
) -> void:
	_base_cam_pos = start_pos
	_cam_look_target = look_at_pos
	_use_look_target = true
	_camera.fov = start_fov
	_label_sub.text = subtitle
	_label_sub.modulate.a = 0.0

	_shot_tween = create_tween().set_parallel(true)
	_shot_tween.tween_property(self, "_base_cam_pos", end_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shot_tween.tween_property(_camera, "fov", end_fov, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if fade_in:
		_fade_rect.color.a = 1.0
		_shot_tween.tween_property(_fade_rect, "color:a", 0.0, 0.9)
	if not subtitle.is_empty():
		var sub_tw: Tween = create_tween()
		sub_tw.tween_interval(0.7)
		sub_tw.tween_property(_label_sub, "modulate:a", 1.0, 0.6)
		sub_tw.tween_interval(maxf(duration - 2.3, 0.5))
		sub_tw.tween_property(_label_sub, "modulate:a", 0.0, 0.6)
	if fade_out:
		var out_tw: Tween = create_tween()
		out_tw.tween_interval(maxf(duration - 0.85, 0.2))
		out_tw.tween_property(_fade_rect, "color:a", 1.0, 0.85)

	await _shot_tween.finished


func _trigger_light_flicker() -> void:
	var panels_root: Node = get_node_or_null("Arquitecture/LigthPanels")
	if panels_root == null:
		return
	for child: Node in panels_root.get_children():
		if child is LightPanel:
			(child as LightPanel)._start_flicker_burst()


func _play_sfx(stream: AudioStream, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	if _audio_sfx and stream:
		_audio_sfx.stream = stream
		_audio_sfx.pitch_scale = pitch
		_audio_sfx.volume_db = vol_db
		_audio_sfx.play()
