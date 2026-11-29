class_name ShiftDirector
extends Node

signal shift_completed(customers_served: int, rules_violated: int)
signal act_changed(act_index: int)

const TOTAL_SHIFT_MINUTES: float = 360.0
const ACT_2_MINUTE: float = 120.0
const ACT_3_MINUTE: float = 180.0
const SHADOW_CLOSER_MINUTE: float = 225.0
const SHADOW_VANISH_MINUTE: float = 280.0
const CLIMAX_BLACKOUT_MINUTE: float = 300.0

const SHADOW_POS_ACT_2 := Vector3(598.8, 101.45, 359.4)
const SHADOW_ROT_ACT_2: float = -13.0
const SHADOW_POS_ACT_3 := Vector3(599.9, 101.45, 356.2)
const SHADOW_ROT_ACT_3: float = -6.0
const FRONT_DOOR_WORLD := Vector3(600.5, 102.5, 352.95)

const BLACKOUT_CLIMAX_LINES: Array[Dictionary] = [
	{
		"speaker": "TÚ",
		"is_manager": false,
		"text": "¿Otra vez la luz? No, ay no... ya son las cinco, no puede ser, tengo que ir al almacén rápido.",
	},
]

const DAWN_EPILOGUE_LINES: Array[Dictionary] = [
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "¿Qué onda, todo bien? Ya viene el de la mañana a relevarte.",
	},
	{
		"speaker": "GERENTE",
		"is_manager": true,
		"text": "Oye, por cierto... ¿no viste a la persona del turno anterior? Su carro se encuentra aquí, pero no está en él; también no me contesta las llamadas desde ayer. Es muy raro.",
	},
]

@export var real_minutes_per_shift: float = 12.0
@export var target_customers: int = 5
@export var player: Node3D
@export var horror_hud: HorrorHUD
@export var phone_dialogue: PhoneDialogue
@export var power_lever: PowerLever
@export var buyer: Node
@export var store_rules_events: StoreRulesEvents
@export var shadow_watcher: ShadowEntity
@export var sky_3d: Node
@export var blackout_voice_lines: Array[AudioStream] = []
@export var epilogue_voice_lines: Array[AudioStream] = []

var shift_minutes: float = 0.0
var current_act: int = 0
var customers_served: int = 0
var rules_violated: int = 0
var rules_survived: int = 0

var _shift_finished: bool = false
var _last_displayed_minute: int = -1
var _shadow_stage: int = 0
var _blackout_triggered: bool = false
var _epilogue_started: bool = false


func _ready() -> void:
	if buyer and buyer.has_signal("order_completed"):
		if not buyer.is_connected("order_completed", _on_customer_served):
			buyer.connect("order_completed", _on_customer_served)
	if store_rules_events:
		if not store_rules_events.rule_violated.is_connected(_on_rule_violated):
			store_rules_events.rule_violated.connect(_on_rule_violated)
		if not store_rules_events.rule_survived.is_connected(_on_rule_survived):
			store_rules_events.rule_survived.connect(_on_rule_survived)
	_sync_clock_displays(true)


func _process(delta: float) -> void:
	if _shift_finished:
		return
	if horror_hud and horror_hud.is_game_over:
		return
	if SceneManager.is_input_locked:
		return

	var minutes_per_real_sec: float = TOTAL_SHIFT_MINUTES / maxf(real_minutes_per_shift * 60.0, 60.0)
	shift_minutes = minf(shift_minutes + delta * minutes_per_real_sec, TOTAL_SHIFT_MINUTES)

	_sync_clock_displays(false)
	_update_act_progression()
	_update_shadow_watcher_progression()

	if shift_minutes >= CLIMAX_BLACKOUT_MINUTE and not _blackout_triggered:
		_trigger_climax_blackout()

	if shift_minutes >= TOTAL_SHIFT_MINUTES and not _epilogue_started:
		_trigger_shift_complete()


func _sync_clock_displays(force: bool) -> void:
	var whole_min: int = int(floor(shift_minutes))
	if not force and whole_min == _last_displayed_minute:
		return
	_last_displayed_minute = whole_min

	if player and player.has_method("set_shift_minutes"):
		player.call("set_shift_minutes", shift_minutes)

	if horror_hud:
		var hour_24: int = int(floor(float(whole_min) / 60.0))
		var display_hour: int = 12 if hour_24 == 0 else hour_24
		var minute: int = whole_min % 60
		var time_str: String = "%02d:%02d AM" % [display_hour, minute]
		var is_3am_danger: bool = hour_24 == 3
		horror_hud.update_clock(time_str, is_3am_danger)


func _update_act_progression() -> void:
	var next_act: int = 1
	if shift_minutes >= CLIMAX_BLACKOUT_MINUTE:
		next_act = 4
	elif shift_minutes >= ACT_3_MINUTE:
		next_act = 3
	elif shift_minutes >= ACT_2_MINUTE:
		next_act = 2

	if next_act != current_act:
		current_act = next_act
		act_changed.emit(current_act)


func _update_shadow_watcher_progression() -> void:
	if shadow_watcher == null:
		return
	if _is_player_looking_at_front_door():
		return

	if _shadow_stage == 0 and shift_minutes >= ACT_2_MINUTE:
		_shadow_stage = 1
		shadow_watcher.global_position = SHADOW_POS_ACT_2
		shadow_watcher.rotation_degrees.y = SHADOW_ROT_ACT_2
	elif _shadow_stage == 1 and shift_minutes >= SHADOW_CLOSER_MINUTE:
		_shadow_stage = 2
		shadow_watcher.global_position = SHADOW_POS_ACT_3
		shadow_watcher.rotation_degrees.y = SHADOW_ROT_ACT_3
	elif _shadow_stage == 2 and shift_minutes >= SHADOW_VANISH_MINUTE:
		_shadow_stage = 3
		shadow_watcher.visible = false


func _is_player_looking_at_front_door() -> bool:
	if player == null:
		return false
	var cam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		return false
	var to_door: Vector3 = (FRONT_DOOR_WORLD - cam.global_position).normalized()
	var forward: Vector3 = -cam.global_transform.basis.z.normalized()
	return forward.dot(to_door) > 0.35


func _trigger_climax_blackout() -> void:
	_blackout_triggered = true
	if power_lever and power_lever.is_power_on:
		power_lever.trip_power()
	if horror_hud:
		horror_hud.show_warning("5:00 AM — ¡APAGÓN! Restaura la luz en el almacén y resiste hasta las 6:00 AM.", 6.0)
	if phone_dialogue:
		phone_dialogue.play_monologue(BLACKOUT_CLIMAX_LINES, blackout_voice_lines)


func _trigger_shift_complete() -> void:
	_epilogue_started = true
	_shift_finished = true
	if shadow_watcher:
		shadow_watcher.visible = false
	_transition_sky_to_dawn()
	shift_completed.emit(customers_served, rules_violated)

	if phone_dialogue:
		if not phone_dialogue.dialogue_finished.is_connected(_on_epilogue_finished):
			phone_dialogue.dialogue_finished.connect(_on_epilogue_finished, CONNECT_ONE_SHOT)
		phone_dialogue.play_monologue(DAWN_EPILOGUE_LINES, epilogue_voice_lines, true, "GERENTE", false)
	else:
		_on_epilogue_finished()


func _transition_sky_to_dawn() -> void:
	if sky_3d == null:
		return
	var tween: Tween = create_tween()
	if sky_3d.get("current_time") != null:
		tween.tween_property(sky_3d, "current_time", 6.1, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if sky_3d.get("ambient_energy") != null:
		tween.parallel().tween_property(sky_3d, "ambient_energy", 0.32, 4.5).set_trans(Tween.TRANS_SINE)


func _on_epilogue_finished() -> void:
	if horror_hud:
		var sanity_val: float = horror_hud.get_current_sanity()
		horror_hud.show_shift_complete(customers_served, rules_violated, sanity_val, rules_survived)


func _on_customer_served() -> void:
	customers_served += 1
	if horror_hud:
		horror_hud.set_store_open_status(true, customers_served, target_customers)


func _on_rule_violated(_rule_id: String, _penalty: float) -> void:
	rules_violated += 1


func _on_rule_survived(_rule_id: String, relief_sanity: float) -> void:
	rules_survived += 1
	if horror_hud:
		horror_hud.update_sanity(horror_hud.get_current_sanity() + relief_sanity)
		horror_hud.show_warning("Regla respetada — lograste mantener la calma (+%d%% cordura)." % int(round(relief_sanity)), 3.2)
