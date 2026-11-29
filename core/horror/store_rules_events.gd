class_name StoreRulesEvents
extends Node

signal rule_violated(rule_id: String, penalty: float)
signal rule_survived(rule_id: String, relief_sanity: float)

const MIN_EVENT_COOLDOWN: float = 55.0
const MAX_EVENT_COOLDOWN: float = 100.0
const FAKE_CALL_DURATION: float = 10.0
const FAKE_CALL_RING_INTERVAL: float = 1.45

const FAKE_CALL_LINES: Array[Dictionary] = [
	{
		"speaker": "GERENTE (?)",
		"is_manager": true,
		"text": "...ven al almacén... estoy aquí atrás... ven solo...",
	},
]

@export var pos_terminal: PosTerminal
@export var coffee_machine: CoffeeMachine
@export var microwave: Microwave
@export var buyer: Buyer
@export var phone_dialogue: PhoneDialogue
@export var rule_failure_sound: AudioStream
@export var microwave_hum_sound: AudioStream
@export var fake_call_ring_sound: AudioStream
@export var fake_call_voice_sound: AudioStream

var _rng := RandomNumberGenerator.new()
var _cooldown_timer: float = 65.0
var _fake_call_active: bool = false
var _fake_call_timer: float = 0.0
var _ring_timer: float = 0.0

var _audio_fail: AudioStreamPlayer = null
var _audio_ring: AudioStreamPlayer = null
var _audio_fake_voice: AudioStreamPlayer = null
var _dread_overlay: ColorRect = null
var _call_banner: PanelContainer = null
var _dread_alpha: float = 0.0
var _active_local_rule_id: String = ""
var _active_local_rule_violated: bool = false


func _ready() -> void:
	_rng.randomize()
	_cooldown_timer = _rng.randf_range(MIN_EVENT_COOLDOWN, MAX_EVENT_COOLDOWN)
	_setup_audio()
	_setup_ui()

	if pos_terminal and not pos_terminal.anomalous_order_violated.is_connected(_on_pos_violated):
		pos_terminal.anomalous_order_violated.connect(_on_pos_violated)
	if coffee_machine and not coffee_machine.haunted_coffee_violated.is_connected(_on_coffee_violated):
		coffee_machine.haunted_coffee_violated.connect(_on_coffee_violated)
	if microwave and not microwave.haunted_microwave_violated.is_connected(_on_microwave_violated):
		microwave.haunted_microwave_violated.connect(_on_microwave_violated)
	if buyer and not buyer.order_requested.is_connected(_on_buyer_order_requested):
		buyer.order_requested.connect(_on_buyer_order_requested)
	if buyer and not buyer.order_completed.is_connected(_on_buyer_order_completed):
		buyer.order_completed.connect(_on_buyer_order_completed)


func _setup_audio() -> void:
	_audio_fail = AudioStreamPlayer.new()
	_audio_fail.name = "AudioStoreRuleFail"
	_audio_fail.stream = rule_failure_sound
	_audio_fail.volume_db = -2.0
	_audio_fail.bus = &"SFX"
	add_child(_audio_fail)

	_audio_ring = AudioStreamPlayer.new()
	_audio_ring.name = "AudioFakeCallRing"
	_audio_ring.stream = fake_call_ring_sound
	_audio_ring.volume_db = -8.0
	_audio_ring.bus = &"SFX"
	add_child(_audio_ring)

	_audio_fake_voice = AudioStreamPlayer.new()
	_audio_fake_voice.name = "AudioFakeCallVoice"
	_audio_fake_voice.stream = fake_call_voice_sound
	_audio_fake_voice.volume_db = 0.0
	_audio_fake_voice.pitch_scale = 0.72
	_audio_fake_voice.bus = &"SFX"
	add_child(_audio_fake_voice)


func _setup_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "StoreRulesLayer"
	canvas.layer = 38
	add_child(canvas)

	_dread_overlay = ColorRect.new()
	_dread_overlay.name = "RuleFailOverlay"
	_dread_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dread_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dread_overlay.color = Color(0.24, 0.015, 0.02, 0.0)
	canvas.add_child(_dread_overlay)

	_call_banner = PanelContainer.new()
	_call_banner.name = "FakeCallBanner"
	_call_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_call_banner.offset_left = -260.0
	_call_banner.offset_top = 26.0
	_call_banner.offset_right = 260.0
	_call_banner.offset_bottom = 86.0
	_call_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call_banner.visible = false

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.02, 0.025, 0.9)
	style.border_width_left = 2
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.95, 0.2, 0.18, 0.85)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_right = 6
	style.corner_radius_bottom_left = 6
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	_call_banner.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.name = "LabelIncomingCall"
	lbl.text = "LLAMADA ENTRANTE: GERENTE   ·   [C] Contestar"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.78))
	lbl.add_theme_font_size_override("font_size", 19)
	_call_banner.add_child(lbl)
	canvas.add_child(_call_banner)


func _exit_tree() -> void:
	HorrorEventLock.release("store_rule")


func _has_active_local_rule() -> bool:
	if _fake_call_active:
		return true
	if coffee_machine and coffee_machine.is_haunted:
		return true
	if microwave and microwave.is_haunted:
		return true
	if pos_terminal and pos_terminal.is_anomalous_order:
		return true
	return false


func _process(delta: float) -> void:
	if _dread_overlay:
		_dread_alpha = lerpf(_dread_alpha, 0.0, 1.0 - exp(-2.2 * delta))
		_dread_overlay.color.a = clampf(_dread_alpha, 0.0, 0.65)

	if _fake_call_active:
		_fake_call_timer -= delta
		_ring_timer -= delta
		if _ring_timer <= 0.0:
			_ring_timer = FAKE_CALL_RING_INTERVAL
			if _audio_ring and _audio_ring.stream:
				_audio_ring.pitch_scale = _rng.randf_range(0.76, 0.84)
				_audio_ring.play()
		if _fake_call_timer <= 0.0:
			_stop_fake_call()
			if not _active_local_rule_violated:
				rule_survived.emit("rule_fake_manager_call", 5.0)
			_active_local_rule_id = ""
			_active_local_rule_violated = false

	if not _active_local_rule_id.is_empty() and not _has_active_local_rule():
		if not _active_local_rule_violated:
			rule_survived.emit(_active_local_rule_id, 4.0)
		_active_local_rule_id = ""
		_active_local_rule_violated = false

	if HorrorEventLock.get_active_event() == "store_rule" and not _has_active_local_rule():
		HorrorEventLock.release("store_rule")

	if HorrorEventLock.is_busy() or _has_active_local_rule():
		return

	var open_sign: OpenSign = get_tree().get_first_node_in_group("open_sign") as OpenSign
	if open_sign == null or not open_sign.is_open:
		return

	_cooldown_timer -= delta
	if _cooldown_timer <= 0.0:
		_cooldown_timer = _rng.randf_range(MIN_EVENT_COOLDOWN, MAX_EVENT_COOLDOWN)
		if HorrorEventLock.try_acquire("store_rule"):
			_trigger_random_store_rule()


func _unhandled_input(event: InputEvent) -> void:
	if not _fake_call_active:
		return
	if event.is_action_pressed("answer_call"):
		_answer_fake_call()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_C:
			_answer_fake_call()
			get_viewport().set_input_as_handled()


func _trigger_random_store_rule() -> void:
	var roll: int = _rng.randi_range(0, 2)
	match roll:
		0:
			trigger_coffee_haunt()
		1:
			trigger_fake_manager_call()
		2:
			trigger_microwave_haunt()


func trigger_pos_anomaly() -> void:
	HorrorEventLock.force_acquire("store_rule")
	if buyer:
		buyer.set_anomalous(true)
		if not buyer.waypoints.is_empty():
			buyer.is_store_open = true
			buyer.is_waiting = false
			buyer.visible = true
			buyer.current_waypoint_index = buyer.door_waypoint_index
			buyer.global_position = buyer.waypoints[buyer.door_waypoint_index] + Vector3(0.0, 0.0, 2.5)
	if pos_terminal:
		pos_terminal.set_anomalous(true)


func trigger_coffee_haunt() -> void:
	HorrorEventLock.force_acquire("store_rule")
	_active_local_rule_id = "rule_coffee_machine"
	_active_local_rule_violated = false
	if coffee_machine:
		coffee_machine.start_haunted_brew(12.0)


func trigger_fake_manager_call() -> void:
	if _fake_call_active:
		return
	HorrorEventLock.force_acquire("store_rule")
	_active_local_rule_id = "rule_fake_manager_call"
	_active_local_rule_violated = false
	_fake_call_active = true
	_fake_call_timer = FAKE_CALL_DURATION
	_ring_timer = 0.05
	if _call_banner:
		var lbl: Label = _call_banner.get_node_or_null("LabelIncomingCall") as Label
		if lbl:
			var answer_btn: String = GameSettings.get_prompt_label("answer_call")
			lbl.text = "LLAMADA ENTRANTE: GERENTE   ·   [%s] Contestar" % answer_btn
		_call_banner.visible = true


func trigger_microwave_haunt() -> void:
	HorrorEventLock.force_acquire("store_rule")
	_active_local_rule_id = "rule_microwave_anomaly"
	_active_local_rule_violated = false
	if microwave:
		microwave.start_haunted_cycle(12.0, microwave_hum_sound)


func _answer_fake_call() -> void:
	_stop_fake_call()
	if _audio_fake_voice and _audio_fake_voice.stream:
		_audio_fake_voice.play()
	if phone_dialogue:
		phone_dialogue.play_monologue(FAKE_CALL_LINES, [], true, "GERENTE (?)", true)
	_apply_rule_penalty("rule_fake_manager_call", 25.0, "Regla #4: El gerente no vuelve a llamar.")


func _stop_fake_call() -> void:
	_fake_call_active = false
	_fake_call_timer = 0.0
	if _call_banner:
		_call_banner.visible = false
	if _audio_ring and _audio_ring.playing:
		_audio_ring.stop()


func _on_buyer_order_requested(_order: Dictionary) -> void:
	if pos_terminal and buyer:
		pos_terminal.set_anomalous(buyer.is_anomalous)


func _on_buyer_order_completed() -> void:
	if pos_terminal:
		pos_terminal.set_anomalous(false)


func _on_pos_violated() -> void:
	_apply_rule_penalty("rule_pos_anomaly", 28.0, "Regla #2: Revisa siempre la pantalla de la caja.")


func _on_coffee_violated() -> void:
	_apply_rule_penalty("rule_coffee_machine", 22.0, "Regla #3: No toques el café si nadie lo puso.")


func _on_microwave_violated() -> void:
	_apply_rule_penalty("rule_microwave_anomaly", 24.0, "Regla #5: No abras el microondas si se prende solo.")


func _apply_rule_penalty(rule_id: String, amount: float, reason: String) -> void:
	_active_local_rule_violated = true
	_dread_alpha = 0.58
	if _audio_fail and _audio_fail.stream:
		_audio_fail.play()
	rule_violated.emit(rule_id, amount)
	var pm: ParanormalManager = get_tree().get_first_node_in_group("paranormal_manager") as ParanormalManager
	if pm:
		pm.reduce_sanity(amount, reason, true)
