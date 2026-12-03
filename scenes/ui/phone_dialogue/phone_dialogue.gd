class_name PhoneDialogue
extends CanvasLayer

signal dialogue_finished

const START_DELAY_SECONDS: float = 0.4
const FALLBACK_CHARS_PER_SECOND: float = 46.0
const MIN_READ_HOLD: float = 1.15
const READ_SECONDS_PER_CHAR: float = 0.02
const POST_VOICE_PAUSE: float = 0.15
const VOICE_TEXT_SYNC_RATIO: float = 0.9

const COLOR_MANAGER := Color(0.95, 0.76, 0.36, 1.0)
const COLOR_EMPLOYEE := Color(0.76, 0.86, 0.94, 1.0)
const OBJECTIVE_LIGHTS: String = "OBJETIVO: Enciende las luces en el almacén"
const OBJECTIVE_OPEN_SIGN: String = "OBJETIVO: Voltea el letrero a \"ABIERTO\" para atender clientes"

const INTRO_LINES: Array[Dictionary] = [
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "¿Bueno? ¿Ya llegaste? Qué bueno, pensé que te me habías quedado dormido.",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Ya estoy adentro, jefe... pero está todo apagado.",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Ah, sí... el del turno anterior, después de salir corriendo, me dijo que hubo fallas en el sistema de luces. ¿Podrías revisar si todavía funciona el sistema eléctrico?",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Si no mal recuerdo, ¿ayer te entregaron tus herramientas de trabajo?",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Sí, pero... ¿por qué el del turno anterior salió corrien...?",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Muy bien, entonces con la linterna que te fue entregada, ¿podrías ir al almacén a revisar el sistema eléctrico?... Ojalá siga funcionando.",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Si funciona me marcas otra vez. Hasta luego...",
	},
]

const POST_INTRO_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Es muy raro mi jefe... pero bueno, necesito este empleo. Aunque... ¿qué habrá sido eso de que salió corriendo?... Sabes qué, mejor lo olvido.",
	},
]

const POWER_ON_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Por fin... qué frío hace aquí atrás.",
	},
]

const STORE_OPENED_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Listo, ya está abierto. A ver qué tal se pone la noche.",
	},
]

const FIRST_CUSTOMER_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "A ver qué quiere este... apenas abro y ya llegó alguien.",
	},
]

const FIRST_ORDER_DONE_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Qué silencio tan raro hay afuera hoy...",
	},
]

@export var power_lever: PowerLever
@export var open_sign: OpenSign
@export var sfx_call_beep: AudioStream
@export var voice_lines: Array[AudioStream] = []
@export var post_intro_voice_lines: Array[AudioStream] = []
@export var power_on_voice: AudioStream
@export var store_opened_voice: AudioStream
@export var first_customer_voice: AudioStream
@export var first_order_done_voice: AudioStream
@export var auto_start: bool = true

@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var header_row: HBoxContainer = $DialoguePanel/MarginContainer/VBoxContainer/HeaderRow
@onready var call_dot: ColorRect = $DialoguePanel/MarginContainer/VBoxContainer/HeaderRow/CallDot
@onready var label_call_header: Label = $DialoguePanel/MarginContainer/VBoxContainer/HeaderRow/LabelCallHeader
@onready var label_speaker: Label = $DialoguePanel/MarginContainer/VBoxContainer/LabelSpeaker
@onready var label_text: Label = $DialoguePanel/MarginContainer/VBoxContainer/LabelText
@onready var label_hint: Label = $DialoguePanel/MarginContainer/VBoxContainer/LabelHint
@onready var objective_panel: PanelContainer = $ObjectivePanel
@onready var label_objective: Label = $ObjectivePanel/MarginContainer/LabelObjective
@onready var audio_beep: AudioStreamPlayer = $AudioBeep
@onready var audio_voice: AudioStreamPlayer = $AudioVoice

var _is_playing: bool = false
var _is_phone_call: bool = true
var _active_lines: Array[Dictionary] = []
var _active_voice_lines: Array[AudioStream] = []
var _line_index: int = -1
var _full_text: String = ""
var _typed_chars: float = 0.0
var _line_hold_timer: float = 0.0
var _current_voice_length: float = 0.0
var _has_active_voice: bool = false
var _waiting_post_voice: bool = false
var _waiting_to_start: bool = false
var _start_delay_timer: float = START_DELAY_SECONDS
var _pulse_time: float = 0.0
var _lights_already_on: bool = false
var _store_already_open: bool = false
var _dialogue_completed: bool = false
var _first_customer_commented: bool = false
var _first_order_commented: bool = false
var _power_on_commented: bool = false
var _store_opened_commented: bool = false
var _dialogue_queue: Array[Dictionary] = []
var _dialogue_fade_tween: Tween = null
var _objective_fade_tween: Tween = null
var _locked_closed: bool = false


func force_close(keep_layer_visible: bool = false, lock_permanently: bool = false) -> void:
	if lock_permanently:
		_locked_closed = true
	var was_call: bool = _is_playing and _is_phone_call
	_is_playing = false
	_is_phone_call = false
	_waiting_to_start = false
	_waiting_post_voice = false
	_has_active_voice = false
	_dialogue_queue.clear()
	if _dialogue_fade_tween and _dialogue_fade_tween.is_valid():
		_dialogue_fade_tween.kill()
	if _objective_fade_tween and _objective_fade_tween.is_valid():
		_objective_fade_tween.kill()
	if audio_voice:
		audio_voice.stop()
	if audio_beep:
		audio_beep.stop()
	if was_call:
		get_tree().call_group("player", "set_phone_call_active", false)
	if dialogue_panel:
		dialogue_panel.visible = false
		dialogue_panel.modulate.a = 0.0
	if objective_panel:
		objective_panel.visible = false
		objective_panel.modulate.a = 0.0
	visible = keep_layer_visible and not _locked_closed


func _ready() -> void:
	add_to_group("phone_dialogue")
	dialogue_panel.visible = false
	dialogue_panel.modulate.a = 0.0
	objective_panel.visible = false
	objective_panel.modulate.a = 0.0

	if audio_beep and sfx_call_beep:
		audio_beep.stream = sfx_call_beep
	if audio_voice and not audio_voice.finished.is_connected(_on_voice_finished):
		audio_voice.finished.connect(_on_voice_finished)

	if power_lever:
		_lights_already_on = power_lever.is_power_on
		if not power_lever.power_restored.is_connected(_on_power_restored):
			power_lever.power_restored.connect(_on_power_restored)

	if open_sign == null:
		open_sign = get_tree().get_first_node_in_group("open_sign") as OpenSign
	if open_sign:
		_store_already_open = open_sign.is_open
		if not open_sign.store_opened.is_connected(_on_store_opened):
			open_sign.store_opened.connect(_on_store_opened)

	var buyer: Node = get_tree().current_scene.get_node_or_null("Buyer") if get_tree().current_scene else null
	if buyer:
		if buyer.has_signal("order_requested") and not buyer.is_connected("order_requested", _on_first_customer_arrived):
			buyer.connect("order_requested", _on_first_customer_arrived)
		if buyer.has_signal("order_completed") and not buyer.is_connected("order_completed", _on_first_order_completed):
			buyer.connect("order_completed", _on_first_order_completed)

	if auto_start:
		_waiting_to_start = true
		_start_delay_timer = START_DELAY_SECONDS


func _process(delta: float) -> void:
	if _locked_closed:
		return
	if _waiting_to_start:
		if SceneManager.is_input_locked:
			return
		_start_delay_timer -= delta
		if _start_delay_timer <= 0.0:
			_waiting_to_start = false
			start_dialogue()
		return

	if not _is_playing:
		return

	_pulse_time += delta
	if call_dot:
		call_dot.modulate.a = 0.55 + 0.45 * sin(_pulse_time * 4.5)

	var total_len: int = _full_text.length()
	if _has_active_voice:
		if _waiting_post_voice:
			_line_hold_timer -= delta
			if _line_hold_timer <= 0.0:
				_advance_line()
		elif audio_voice and audio_voice.playing:
			var sync_duration: float = maxf(_current_voice_length * VOICE_TEXT_SYNC_RATIO, 0.25)
			var progress: float = clampf(audio_voice.get_playback_position() / sync_duration, 0.0, 1.0)
			label_text.visible_characters = maxi(label_text.visible_characters, int(ceil(progress * float(total_len))))
		return

	if label_text.visible_characters < total_len:
		_typed_chars += FALLBACK_CHARS_PER_SECOND * delta
		label_text.visible_characters = mini(int(_typed_chars), total_len)
		if label_text.visible_characters >= total_len:
			_line_hold_timer = maxf(MIN_READ_HOLD, float(total_len) * READ_SECONDS_PER_CHAR)
	else:
		_line_hold_timer -= delta
		if _line_hold_timer <= 0.0:
			_advance_line()


func _unhandled_input(event: InputEvent) -> void:
	if GameSettings.update_input_device(event) and _is_playing:
		_update_dialogue_hint()
	if not _is_playing:
		return
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		if event.is_action_pressed("interact") and _player_has_interactable():
			return
	if event.is_action_pressed("dialogue_skip") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_KP_ENTER):
		_end_dialogue()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("dialogue_advance"):
		_skip_or_advance()
		get_viewport().set_input_as_handled()


func _player_has_interactable() -> bool:
	var player: Node = get_tree().get_first_node_in_group("player")
	return player != null and player.get("current_interactable") != null


func start_dialogue() -> void:
	if _locked_closed or _is_playing or INTRO_LINES.is_empty():
		return
	if not POST_INTRO_LINES.is_empty():
		_dialogue_queue.append({
			"lines": POST_INTRO_LINES,
			"clips": post_intro_voice_lines,
			"is_phone_call": false,
			"caller_title": "",
			"is_creepy": false,
		})
	_begin_sequence(INTRO_LINES, voice_lines, true, "GERENTE", false)


func play_monologue(
	lines: Array[Dictionary],
	clips: Array[AudioStream] = [],
	is_phone_call: bool = false,
	caller_title: String = "GERENTE",
	is_creepy: bool = false
) -> void:
	if _locked_closed or lines.is_empty():
		return
	if _is_playing:
		_dialogue_queue.append({
			"lines": lines,
			"clips": clips,
			"is_phone_call": is_phone_call,
			"caller_title": caller_title,
			"is_creepy": is_creepy,
		})
		return
	_begin_sequence(lines, clips, is_phone_call, caller_title, is_creepy)


func _begin_sequence(
	lines: Array[Dictionary],
	clips: Array[AudioStream],
	is_phone_call: bool,
	caller_title: String = "GERENTE",
	is_creepy: bool = false
) -> void:
	_is_playing = true
	_is_phone_call = is_phone_call
	_active_lines = lines
	_active_voice_lines = clips
	_line_index = -1
	_pulse_time = 0.0
	if header_row:
		header_row.visible = is_phone_call
	label_call_header.text = "EN LLAMADA — " + caller_title
	_update_dialogue_hint()
	dialogue_panel.visible = true
	_fade_dialogue(1.0, 0.25)
	if is_phone_call:
		_play_beep(1.15)
		get_tree().call_group("player", "set_phone_call_active", true, caller_title, is_creepy)
	_advance_line()


func _update_dialogue_hint() -> void:
	if label_hint == null:
		return
	var adv: String = GameSettings.get_prompt_label("dialogue_advance") if GameSettings.is_using_gamepad else "Espacio"
	var skip: String = GameSettings.get_prompt_label("dialogue_skip") if GameSettings.is_using_gamepad else "Enter"
	var skip_word: String = "Saltar llamada" if _is_phone_call else "Saltar"
	label_hint.text = "[%s] Continuar   ·   [%s] %s" % [adv, skip, skip_word]


func _skip_or_advance() -> void:
	if _has_active_voice:
		if audio_voice and audio_voice.playing:
			audio_voice.stop()
		_advance_line()
		return
	if label_text.visible_characters < _full_text.length():
		label_text.visible_characters = _full_text.length()
		_line_hold_timer = maxf(MIN_READ_HOLD, float(_full_text.length()) * READ_SECONDS_PER_CHAR)
	else:
		_advance_line()


func _advance_line() -> void:
	_line_index += 1
	if _line_index >= _active_lines.size():
		_end_dialogue()
		return

	var entry: Dictionary = _active_lines[_line_index]
	var speaker: String = String(entry.get("speaker", ""))
	var is_manager: bool = bool(entry.get("is_manager", true))
	_full_text = String(entry.get("text", ""))
	_typed_chars = 0.0
	_line_hold_timer = 0.0
	_has_active_voice = false
	_waiting_post_voice = false
	_current_voice_length = 0.0

	label_speaker.text = speaker
	label_speaker.modulate = COLOR_MANAGER if is_manager else COLOR_EMPLOYEE
	label_text.text = _full_text
	label_text.visible_characters = 0

	if audio_voice and _line_index < _active_voice_lines.size():
		var clip: AudioStream = _active_voice_lines[_line_index]
		if clip != null:
			_has_active_voice = true
			_current_voice_length = clip.get_length()
			audio_voice.stream = clip
			audio_voice.play()


func _on_voice_finished() -> void:
	if not _is_playing or not _has_active_voice:
		return
	label_text.visible_characters = _full_text.length()
	_waiting_post_voice = true
	_line_hold_timer = POST_VOICE_PAUSE


func _end_dialogue() -> void:
	if not _is_playing:
		return
	var was_phone_call: bool = _is_phone_call
	_is_playing = false
	if was_phone_call:
		_dialogue_completed = true
	_has_active_voice = false
	_waiting_post_voice = false
	if audio_voice and audio_voice.playing:
		audio_voice.stop()
	if was_phone_call:
		_play_beep(0.78)
		get_tree().call_group("player", "set_phone_call_active", false)

	_refresh_objective()
	dialogue_finished.emit()

	if not _dialogue_queue.is_empty():
		var next_item: Dictionary = _dialogue_queue.pop_front()
		var next_lines: Array[Dictionary] = next_item.get("lines", [])
		var next_clips: Array[AudioStream] = next_item.get("clips", [])
		var next_call: bool = bool(next_item.get("is_phone_call", false))
		var next_caller: String = String(next_item.get("caller_title", "GERENTE"))
		var next_creepy: bool = bool(next_item.get("is_creepy", false))
		_begin_sequence(next_lines, next_clips, next_call, next_caller, next_creepy)
		return

	var tween: Tween = _fade_dialogue(0.0, 0.35)
	tween.tween_callback(func() -> void:
		if not _is_playing:
			dialogue_panel.visible = false
	)


func _on_power_restored(_player: Node3D) -> void:
	_lights_already_on = true
	if _is_playing and _is_phone_call:
		_end_dialogue()
	_refresh_objective()
	if not _power_on_commented:
		_power_on_commented = true
		play_monologue(POWER_ON_LINES, _single_clip(power_on_voice))


func _on_store_opened() -> void:
	_store_already_open = true
	_refresh_objective()
	if not _store_opened_commented:
		_store_opened_commented = true
		play_monologue(STORE_OPENED_LINES, _single_clip(store_opened_voice))


func _on_first_customer_arrived(_order: Variant = null) -> void:
	if _first_customer_commented:
		return
	_first_customer_commented = true
	play_monologue(FIRST_CUSTOMER_LINES, _single_clip(first_customer_voice))


func _on_first_order_completed() -> void:
	if _first_order_commented:
		return
	_first_order_commented = true
	play_monologue(FIRST_ORDER_DONE_LINES, _single_clip(first_order_done_voice))


func _single_clip(stream: AudioStream) -> Array[AudioStream]:
	var clips: Array[AudioStream] = []
	if stream != null:
		clips.append(stream)
	return clips


func _refresh_objective() -> void:
	if not _dialogue_completed or objective_panel == null:
		return

	var next_text: String = ""
	if not _lights_already_on:
		next_text = OBJECTIVE_LIGHTS
	elif not _store_already_open:
		next_text = OBJECTIVE_OPEN_SIGN

	if next_text.is_empty():
		if objective_panel.visible:
			var hide_tween: Tween = _fade_control(objective_panel, 0.0, 0.45)
			hide_tween.tween_callback(func() -> void: objective_panel.visible = false)
		return

	if objective_panel.visible and label_objective.text != next_text:
		var swap_tween: Tween = _fade_control(objective_panel, 0.0, 0.25)
		swap_tween.tween_callback(func() -> void:
			label_objective.text = next_text
			_fade_control(objective_panel, 1.0, 0.35)
		)
	else:
		label_objective.text = next_text
		objective_panel.visible = true
		_fade_control(objective_panel, 1.0, 0.35)


func _play_beep(pitch: float) -> void:
	if audio_beep and audio_beep.stream:
		audio_beep.pitch_scale = pitch
		audio_beep.play()


func _fade_dialogue(target_alpha: float, duration: float) -> Tween:
	if _dialogue_fade_tween and _dialogue_fade_tween.is_valid():
		_dialogue_fade_tween.kill()
	_dialogue_fade_tween = create_tween()
	_dialogue_fade_tween.tween_property(dialogue_panel, "modulate:a", target_alpha, duration).set_trans(Tween.TRANS_SINE)
	return _dialogue_fade_tween


func _fade_control(ctrl: Control, target_alpha: float, duration: float) -> Tween:
	if ctrl == objective_panel:
		if _objective_fade_tween and _objective_fade_tween.is_valid():
			_objective_fade_tween.kill()
		_objective_fade_tween = create_tween()
		_objective_fade_tween.tween_property(ctrl, "modulate:a", target_alpha, duration).set_trans(Tween.TRANS_SINE)
		return _objective_fade_tween
	var tween: Tween = create_tween()
	tween.tween_property(ctrl, "modulate:a", target_alpha, duration).set_trans(Tween.TRANS_SINE)
	return tween
