extends Control

var bg_video: VideoStreamPlayer
var btn_start: Button
var btn_config: Button
var btn_exit: Button

var main_menu_container: VBoxContainer
var config_container: VBoxContainer

var slider_volume: HSlider
var slider_brightness: HSlider
var btn_back: Button

var brightness_overlay: ColorRect

var hover_sound: AudioStreamPlayer
var click_sound: AudioStreamPlayer

func _ready():
	# Pantalla Completa
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	
	# Setup Background Video
	bg_video = VideoStreamPlayer.new()
	bg_video.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_video.expand = true
	bg_video.stream = load("res://animated-background.ogv")
	bg_video.autoplay = true
	bg_video.loop = true
	add_child(bg_video)
	
	# Filtro oscuro general para darle ese toque cinemático y hacer que resalte el texto
	var dark_overlay = ColorRect.new()
	dark_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark_overlay.color = Color(0, 0, 0, 0.4)
	dark_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark_overlay)
	
	# Filtro de brillo configurable por el usuario
	brightness_overlay = ColorRect.new()
	brightness_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	brightness_overlay.color = Color(0, 0, 0, 0)
	brightness_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(brightness_overlay)
	
	# Contenedor centrado
	var center =  Control.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	
	# --- MAIN MENU CONTAINER ---
	main_menu_container = VBoxContainer.new()
	main_menu_container.add_theme_constant_override("separation", 10)
	main_menu_container.position = Vector2(150, 300) 
	center.add_child(main_menu_container)
	
	# Botones con el texto exacto de la imagen
	btn_start = _create_menu_button(" Nueva Partida ")
	var btn_continue = _create_menu_button(" Continuar ")
	btn_config = _create_menu_button(" Opciones ")
	var btn_credits = _create_menu_button(" Créditos ")
	btn_exit = _create_menu_button(" Salir ")
	
	main_menu_container.add_child(btn_start)
	main_menu_container.add_child(btn_continue)
	main_menu_container.add_child(btn_config)
	main_menu_container.add_child(btn_credits)
	main_menu_container.add_child(btn_exit)
	
	# --- CONFIGURATION CONTAINER ---
	config_container = VBoxContainer.new()
	config_container.add_theme_constant_override("separation", 15)
	config_container.hide()
	center.add_child(config_container)
	
	var config_title = Label.new()
	config_title.text = " Opciones "
	config_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	config_title.add_theme_font_size_override("font_size", 16)
	config_title.add_theme_color_override("font_color", Color.WHITE)
	config_container.add_child(config_title)
	
	var config_spacer1 = Control.new()
	config_spacer1.custom_minimum_size = Vector2(0, 10)
	config_container.add_child(config_spacer1)
	
	var vol_hbox = HBoxContainer.new()
	var vol_label = Label.new()
	vol_label.text = "Volumen"
	vol_label.custom_minimum_size = Vector2(80, 0)
	vol_label.add_theme_font_size_override("font_size", 14)
	slider_volume = HSlider.new()
	slider_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_volume.custom_minimum_size = Vector2(150, 15)
	slider_volume.min_value = 0.0
	slider_volume.max_value = 1.0
	slider_volume.step = 0.05
	slider_volume.value = 0.8
	vol_hbox.add_child(vol_label)
	vol_hbox.add_child(slider_volume)
	config_container.add_child(vol_hbox)
	
	var bright_hbox = HBoxContainer.new()
	var bright_label = Label.new()
	bright_label.text = "Brillo"
	bright_label.custom_minimum_size = Vector2(80, 0)
	bright_label.add_theme_font_size_override("font_size", 14)
	slider_brightness = HSlider.new()
	slider_brightness.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider_brightness.custom_minimum_size = Vector2(150, 15)
	slider_brightness.min_value = -1.0 
	slider_brightness.max_value = 0.0
	slider_brightness.step = 0.1
	slider_brightness.value = 0.0
	bright_hbox.add_child(bright_label)
	bright_hbox.add_child(slider_brightness)
	config_container.add_child(bright_hbox)
	
	var config_spacer2 = Control.new()
	config_spacer2.custom_minimum_size = Vector2(0, 15)
	config_container.add_child(config_spacer2)
	
	btn_back = _create_menu_button(" Volver ")
	config_container.add_child(btn_back)
	
	# --- AUDIO SETUP ---
	hover_sound = AudioStreamPlayer.new()
	click_sound = AudioStreamPlayer.new()
	add_child(hover_sound)
	add_child(click_sound)
	
	# Sonidos más sutiles y elegantes acordes al diseño
	hover_sound.stream = _generate_beep(440.0, 0.03, 0.1) 
	click_sound.stream = _generate_beep(660.0, 0.08, 0.3)
	
	# --- CONNECTIONS ---
	btn_start.pressed.connect(_on_btn_start_pressed)
	btn_continue.pressed.connect(_on_btn_start_pressed) # Mismo dummy para continuar
	btn_config.pressed.connect(_on_btn_config_pressed)
	btn_credits.pressed.connect(_on_btn_start_pressed) # Mismo dummy para créditos
	btn_exit.pressed.connect(_on_btn_exit_pressed)
	btn_back.pressed.connect(_on_btn_back_pressed)
	
	slider_volume.value_changed.connect(_on_volume_changed)
	slider_brightness.value_changed.connect(_on_brightness_changed)
	
	slider_volume.focus_entered.connect(func(): hover_sound.play())
	slider_brightness.focus_entered.connect(func(): hover_sound.play())
	
	# Focus neighbors (Teclado)
	btn_start.focus_neighbor_top = btn_start.get_path_to(btn_exit)
	btn_start.focus_neighbor_bottom = btn_start.get_path_to(btn_continue)
	
	btn_continue.focus_neighbor_top = btn_continue.get_path_to(btn_start)
	btn_continue.focus_neighbor_bottom = btn_continue.get_path_to(btn_config)
	
	btn_config.focus_neighbor_top = btn_config.get_path_to(btn_continue)
	btn_config.focus_neighbor_bottom = btn_config.get_path_to(btn_credits)
	
	btn_credits.focus_neighbor_top = btn_credits.get_path_to(btn_config)
	btn_credits.focus_neighbor_bottom = btn_credits.get_path_to(btn_exit)
	
	btn_exit.focus_neighbor_top = btn_exit.get_path_to(btn_credits)
	btn_exit.focus_neighbor_bottom = btn_exit.get_path_to(btn_start)
	
	slider_volume.focus_neighbor_top = slider_volume.get_path_to(btn_back)
	slider_volume.focus_neighbor_bottom = slider_volume.get_path_to(slider_brightness)
	
	slider_brightness.focus_neighbor_top = slider_brightness.get_path_to(slider_volume)
	slider_brightness.focus_neighbor_bottom = slider_brightness.get_path_to(btn_back)
	
	btn_back.focus_neighbor_top = btn_back.get_path_to(slider_brightness)
	btn_back.focus_neighbor_bottom = btn_back.get_path_to(slider_volume)
	
	_on_volume_changed(slider_volume.value)
	btn_start.grab_focus()

func _create_menu_button(button_text: String) -> Button:
	var btn = Button.new()
	btn.text = button_text
	
	# Tamaño más pequeño para que no abarque tanto en pantalla grande
	btn.custom_minimum_size = Vector2(220, 32)
	btn.add_theme_font_size_override("font_size", 14)
	
	# Estilo elegante, minimalista y transparente
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.05, 0.05, 0.05, 0.2) # Casi transparente
	normal_style.set_border_width_all(1)
	normal_style.border_color = Color(1.0, 1.0, 1.0, 0.35) # Borde blanco sutil
	normal_style.set_corner_radius_all(0) # Cuadrado perfecto como en la imagen
	btn.add_theme_stylebox_override("normal", normal_style)
	
	var hover_style = StyleBoxFlat.new()
	hover_style.bg_color = Color(1.0, 1.0, 1.0, 0.15) # Fondo un poco más claro al hacer hover
	hover_style.set_border_width_all(1)
	hover_style.border_color = Color(1.0, 1.0, 1.0, 1.0) # Borde blanco sólido
	hover_style.set_corner_radius_all(0)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("focus", hover_style)
	
	btn.pivot_offset = btn.custom_minimum_size / 2.0
	
	btn.mouse_entered.connect(func():
		btn.grab_focus()
	)
	
	btn.focus_entered.connect(func():
		hover_sound.play()
		var tween = create_tween()
		tween.set_trans(Tween.TRANS_SINE)
		tween.set_ease(Tween.EASE_OUT)
		# Animación mucho más sutil y elegante (3% más grande en lugar de 10%)
		tween.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.1) 
	)
	
	btn.focus_exited.connect(func():
		var tween = create_tween()
		tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.1)
	)
	
	return btn

# --- BUTTON SIGNALS ---

func _on_btn_start_pressed():
	click_sound.play()
	# Dummy function que solo muestra que pronto estará
	if get_viewport().gui_get_focus_owner() is Button:
		var btn = get_viewport().gui_get_focus_owner()
		var original = btn.text
		btn.text = " Partida nueva "
		await get_tree().create_timer(0.8).timeout
		btn.text = original

func _on_btn_config_pressed():
	click_sound.play()
	main_menu_container.hide()
	config_container.show()
	slider_volume.grab_focus()

func _on_btn_exit_pressed():
	click_sound.play()
	await get_tree().create_timer(0.2).timeout
	get_tree().quit()

func _on_btn_back_pressed():
	click_sound.play()
	config_container.hide()
	main_menu_container.show()
	btn_config.grab_focus()

# --- CONFIG SIGNALS ---

func _on_volume_changed(value: float):
	var bus_idx = AudioServer.get_bus_index("Master")
	if value <= 0.0:
		AudioServer.set_bus_mute(bus_idx, true)
	else:
		AudioServer.set_bus_mute(bus_idx, false)
		var db = linear_to_db(value)
		AudioServer.set_bus_volume_db(bus_idx, db)

func _on_brightness_changed(value: float):
	brightness_overlay.color = Color(0, 0, 0, abs(value))

# --- PROCEDURAL SOUND GENERATOR ---
func _generate_beep(freq: float, duration: float, volume: float = 1.0) -> AudioStreamWAV:
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 44100
	stream.stereo = false
	
	var sample_count = int(stream.mix_rate * duration)
	var data = PackedByteArray()
	data.resize(sample_count * 2)
	
	for i in range(sample_count):
		var time = i / float(stream.mix_rate)
		var wave = sin(2.0 * PI * freq * time)
		if wave > 0: wave = 1.0
		else: wave = -1.0
		
		wave = lerp(sin(2.0 * PI * freq * time), wave, 0.3)
		
		var env = 1.0
		if time < 0.01: env = time / 0.01
		elif time > duration - 0.01: env = (duration - time) / 0.01
		
		var sample = int(wave * env * volume * 32767.0)
		data.encode_s16(i * 2, sample)
		
	stream.data = data
	return stream
