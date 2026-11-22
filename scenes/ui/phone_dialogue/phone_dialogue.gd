class_name PhoneDialogue
extends CanvasLayer

signal dialogue_finished

const START_DELAY_SECONDS: float = 0.8
const FALLBACK_CHARS_PER_SECOND: float = 42.0
const MIN_READ_HOLD: float = 1.6
const READ_SECONDS_PER_CHAR: float = 0.028
const POST_VOICE_PAUSE: float = 0.35
const VOICE_TEXT_SYNC_RATIO: float = 0.9

const COLOR_MANAGER := Color(0.95, 0.76, 0.36, 1.0)
const COLOR_EMPLOYEE := Color(0.76, 0.86, 0.94, 1.0)

const INTRO_LINES: Array[Dictionary] = [
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "¿Bueno? ¿Ya llegaste a la tienda? Qué bueno, pensé que no ibas a alcanzar el turno.",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Sí, jefe, acabo de entrar... pero está todo completamente a oscuras.",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Ah, sí, se me olvidó avisarte. El turno anterior bajó el interruptor general por una falla de voltaje.",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Usa tu linterna y vete al almacén. Ahí está la palanca de luz en la pared.",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Entendido, voy para allá a subirla. ¿Alguna novedad para esta noche?",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Lo de siempre: surte los estantes, voltea el letrero a abierto y atiende a todos los que lleguen a la ventanilla.",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "La tienda es vieja, así que no le hagas caso si escuchas ruidos raros. Sube la luz, quédate hasta las seis y nos vemos en la mañana.",
	},
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "Está bien, jefe. Ahorita prendo las luces.",
	},
]

@export var power_lever: PowerLever
@export var sfx_call_beep: AudioStream
@export var voice_lines: Array[AudioStream] = []
@export var auto_start: bool = true

@onready var dialogue_panel: PanelContainer = $DialoguePanel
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


func _ready() -> void:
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

	if auto_start:
		_waiting_to_start = true
		_start_delay_timer = START_DELAY_SECONDS


func _process(delta: float) -> void:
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
	if not _is_playing:
		return
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.keycode == KEY_TAB:
				_end_dialogue()
				get_viewport().set_input_as_handled()
			elif key_ev.keycode == KEY_SPACE or key_ev.keycode == KEY_ENTER:
				_skip_or_advance()
				get_viewport().set_input_as_handled()


func start_dialogue() -> void:
	if _is_playing or INTRO_LINES.is_empty():
		return
	_is_playing = true
	_line_index = -1
	_pulse_time = 0.0
	label_call_header.text = "EN LLAMADA — GERENTE DE TIENDA"
	dialogue_panel.visible = true
	_fade_control(dialogue_panel, 1.0, 0.3)
	_play_beep(1.15)
	_advance_line()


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
	if _line_index >= INTRO_LINES.size():
		_end_dialogue()
		return

	var entry: Dictionary = INTRO_LINES[_line_index]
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

	if audio_voice and _line_index < voice_lines.size():
		var clip: AudioStream = voice_lines[_line_index]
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
	_is_playing = false
	_has_active_voice = false
	_waiting_post_voice = false
	if audio_voice and audio_voice.playing:
		audio_voice.stop()
	_play_beep(0.78)
	var tween: Tween = _fade_control(dialogue_panel, 0.0, 0.35)
	tween.tween_callback(func() -> void: dialogue_panel.visible = false)

	if not _lights_already_on and (power_lever == null or not power_lever.is_power_on):
		label_objective.text = "OBJETIVO: Enciende las luces en el almacén"
		objective_panel.visible = true
		_fade_control(objective_panel, 1.0, 0.35)

	dialogue_finished.emit()


func _on_power_restored(_player: Node3D) -> void:
	_lights_already_on = true
	if objective_panel and objective_panel.visible:
		var tween: Tween = _fade_control(objective_panel, 0.0, 0.45)
		tween.tween_callback(func() -> void: objective_panel.visible = false)


func _play_beep(pitch: float) -> void:
	if audio_beep and audio_beep.stream:
		audio_beep.pitch_scale = pitch
		audio_beep.play()


func _fade_control(ctrl: Control, target_alpha: float, duration: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_property(ctrl, "modulate:a", target_alpha, duration).set_trans(Tween.TRANS_SINE)
	return tween
