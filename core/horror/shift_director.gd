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
const MANAGER_DOOR_POS := Vector3(600.5, 101.45, 354.15)
const ENDING_SHADOW_START := Vector3(600.5, 101.45, 372.0)
const ENDING_STRIKE_START_Z: float = 359.5
const ENDING_STRIKE_TARGET_Z: float = 354.65
const DOOR_APPROACH_DISTANCE: float = 3.8
const ENDING_RUN_SPEED: float = 10.5
const ENDING_STRIKE_DURATION: float = 0.54
const ENDING_CHARGE_LEAD_BEFORE_END: float = 1.65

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
@export var storage_door_peek_event: StorageDoorPeekEvent
@export var shadow_watcher: ShadowEntity
@export var manager_character: Node3D
@export var sky_3d: Node
@export var blackout_voice_lines: Array[AudioStream] = []
@export var epilogue_voice_lines: Array[AudioStream] = []
@export var title_cut_sting: AudioStream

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
var _waiting_for_door_approach: bool = false
var _ending_dialogue_active: bool = false
var _ending_shadow_creeping: bool = false
var _ending_charge_countdown: float = -1.0
var _ending_running: bool = false
var _ending_leaping: bool = false
var _ending_scare_played: bool = false
var _ending_leap_elapsed: float = 0.0
var _ending_leap_origin: Vector3 = Vector3.ZERO
var _ending_cut_done: bool = false
var _sanity_attack_active: bool = false
var _audio_sting: AudioStreamPlayer = null
var _rng := RandomNumberGenerator.new()
var _micro_event_timer: float = 28.0
var _cached_open_sign: OpenSign = null


func _ready() -> void:
	_rng.randomize()
	if buyer and buyer.has_signal("order_completed"):
		if not buyer.is_connected("order_completed", _on_customer_served):
			buyer.connect("order_completed", _on_customer_served)
	if store_rules_events:
		if not store_rules_events.rule_violated.is_connected(_on_rule_violated):
			store_rules_events.rule_violated.connect(_on_rule_violated)
		if not store_rules_events.rule_survived.is_connected(_on_rule_survived):
			store_rules_events.rule_survived.connect(_on_rule_survived)
	if manager_character:
		manager_character.visible = false
	_audio_sting = AudioStreamPlayer.new()
	_audio_sting.name = "AudioTitleCutSting"
	_audio_sting.stream = title_cut_sting
	_audio_sting.volume_db = 2.0
	_audio_sting.bus = &"SFX"
	_audio_sting.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_audio_sting)
	_sync_clock_displays(true)


func _process(delta: float) -> void:
	if _ending_cut_done:
		return
	if _waiting_for_door_approach:
		_process_door_approach()
		return
	if _ending_shadow_creeping:
		_process_ending_shadow_creep(delta)
		return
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
	_process_sanity_dynamics(delta)
	_process_low_sanity_micro_events(delta)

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
	if shadow_watcher.is_doorway_peeking():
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
	if storage_door_peek_event:
		storage_door_peek_event.arm_climax_5am()
	if power_lever and power_lever.is_power_on:
		power_lever.trip_power()
	if horror_hud:
		horror_hud.show_warning("5:00 AM — ¡APAGÓN! Restaura la luz en el almacén y resiste hasta las 6:00 AM.", 6.0)
	if phone_dialogue:
		phone_dialogue.play_monologue(BLACKOUT_CLIMAX_LINES, blackout_voice_lines)


func debug_trigger_5am_climax() -> void:
	shift_minutes = CLIMAX_BLACKOUT_MINUTE
	_blackout_triggered = false
	_shift_finished = false
	_epilogue_started = false
	_shadow_stage = 3
	if shadow_watcher and not shadow_watcher.is_doorway_peeking():
		shadow_watcher.visible = false
	if phone_dialogue:
		phone_dialogue.force_close(true)
	_sync_clock_displays(true)
	_update_act_progression()
	_trigger_climax_blackout()


func debug_trigger_ending() -> void:
	shift_minutes = 360.0
	_blackout_triggered = true
	_ending_cut_done = false
	_ending_dialogue_active = false
	_ending_shadow_creeping = false
	_ending_charge_countdown = -1.0
	_ending_running = false
	_ending_leaping = false
	_ending_scare_played = false
	_ending_leap_elapsed = 0.0
	if phone_dialogue:
		phone_dialogue.force_close(true)
	_sync_clock_displays(true)
	_trigger_shift_complete()


func _trigger_shift_complete() -> void:
	_epilogue_started = true
	_shift_finished = true
	if storage_door_peek_event:
		storage_door_peek_event.disarm_climax_5am()
	if shadow_watcher:
		shadow_watcher.cancel_doorway_peek()
		shadow_watcher.global_position = ENDING_SHADOW_START
		shadow_watcher.rotation_degrees = Vector3.ZERO
		shadow_watcher.visible = true
		if shadow_watcher.has_method("play_idle"):
			shadow_watcher.call("play_idle")
	if manager_character:
		manager_character.global_position = MANAGER_DOOR_POS
		manager_character.rotation_degrees.y = 0.0
		manager_character.visible = true
	_transition_sky_to_dawn()
	shift_completed.emit(customers_served, rules_violated)
	if horror_hud:
		horror_hud.show_warning("6:00 AM — El gerente llegó a la puerta. Acércate a la entrada.", 8.0)
	_waiting_for_door_approach = true


func _process_door_approach() -> void:
	if player == null:
		_start_manager_door_ending()
		return
	var dist: float = Vector2(player.global_position.x - FRONT_DOOR_WORLD.x, player.global_position.z - FRONT_DOOR_WORLD.z).length()
	if dist <= DOOR_APPROACH_DISTANCE:
		_start_manager_door_ending()


func _start_manager_door_ending() -> void:
	_waiting_for_door_approach = false
	_ending_dialogue_active = true
	_ending_shadow_creeping = true
	_ending_running = false
	_ending_leaping = false
	_ending_scare_played = false
	_ending_leap_elapsed = 0.0
	_ending_charge_countdown = _estimate_epilogue_duration() - ENDING_CHARGE_LEAD_BEFORE_END

	if shadow_watcher:
		shadow_watcher.global_position = ENDING_SHADOW_START
		shadow_watcher.rotation_degrees = Vector3.ZERO
		shadow_watcher.visible = true
		if shadow_watcher.has_method("play_idle"):
			shadow_watcher.call("play_idle")

	if phone_dialogue:
		phone_dialogue.force_close(true)
		if not phone_dialogue.dialogue_finished.is_connected(_on_epilogue_finished):
			phone_dialogue.dialogue_finished.connect(_on_epilogue_finished, CONNECT_ONE_SHOT)
		phone_dialogue.play_monologue(DAWN_EPILOGUE_LINES, epilogue_voice_lines, false, "GERENTE", false)
	else:
		_on_epilogue_finished()


func _estimate_epilogue_duration() -> float:
	var total: float = 0.0
	for stream: AudioStream in epilogue_voice_lines:
		if stream != null:
			total += stream.get_length() + 0.25
	if total <= 0.5:
		total = 8.5
	return maxf(total, 3.0)


func _start_ending_charge() -> void:
	if _ending_running or _ending_leaping or _ending_cut_done:
		return
	_ending_running = true
	_ending_charge_countdown = -1.0
	if shadow_watcher:
		if shadow_watcher.has_method("play_run"):
			shadow_watcher.call("play_run")
		if shadow_watcher.audio_steps and not shadow_watcher.audio_steps.playing:
			shadow_watcher.audio_steps.pitch_scale = 1.35
			shadow_watcher.audio_steps.play()


func _process_ending_shadow_creep(delta: float) -> void:
	if _ending_cut_done:
		return

	if not _ending_running and not _ending_leaping:
		if _ending_charge_countdown >= 0.0:
			_ending_charge_countdown -= delta
			if _ending_charge_countdown <= 0.0:
				_start_ending_charge()
		return

	if shadow_watcher == null:
		_execute_borvia_smash_cut()
		return

	if _ending_running and not _ending_leaping:
		shadow_watcher.global_position.z = maxf(ENDING_STRIKE_START_Z, shadow_watcher.global_position.z - ENDING_RUN_SPEED * delta)
		if shadow_watcher.global_position.z <= ENDING_STRIKE_START_Z + 0.05:
			_ending_leaping = true
			_ending_leap_elapsed = 0.0
			_ending_leap_origin = shadow_watcher.global_position
			if shadow_watcher.has_method("play_strike"):
				shadow_watcher.call("play_strike")
			if shadow_watcher.audio_steps:
				shadow_watcher.audio_steps.stop()
			if not _ending_scare_played and shadow_watcher.audio_scare:
				_ending_scare_played = true
				shadow_watcher.audio_scare.play()
		return

	if _ending_leaping:
		_ending_leap_elapsed += delta
		var t: float = clampf(_ending_leap_elapsed / ENDING_STRIKE_DURATION, 0.0, 1.0)
		var pos: Vector3 = _ending_leap_origin
		pos.z = lerpf(_ending_leap_origin.z, ENDING_STRIKE_TARGET_Z, t)
		shadow_watcher.global_position = pos
		if t >= 0.80:
			_execute_borvia_smash_cut()


func _execute_borvia_smash_cut() -> void:
	if _ending_cut_done:
		return
	_ending_cut_done = true
	_ending_shadow_creeping = false
	_ending_running = false
	_ending_leaping = false
	if phone_dialogue:
		if phone_dialogue.dialogue_finished.is_connected(_on_epilogue_finished):
			phone_dialogue.dialogue_finished.disconnect(_on_epilogue_finished)
		phone_dialogue.force_close()
	if shadow_watcher:
		if shadow_watcher.audio_steps:
			shadow_watcher.audio_steps.stop()
		if shadow_watcher.audio_drone:
			shadow_watcher.audio_drone.stop()
		if shadow_watcher.audio_scare:
			shadow_watcher.audio_scare.stop()
	if _audio_sting and _audio_sting.stream:
		_audio_sting.play()
	if horror_hud:
		var sanity_val: float = horror_hud.get_current_sanity()
		horror_hud.show_borvia_title_cut(customers_served, rules_violated, sanity_val, rules_survived)


func _transition_sky_to_dawn() -> void:
	if sky_3d == null:
		return
	var tween: Tween = create_tween()
	if sky_3d.get("current_time") != null:
		tween.tween_property(sky_3d, "current_time", 6.1, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if sky_3d.get("ambient_energy") != null:
		tween.parallel().tween_property(sky_3d, "ambient_energy", 0.32, 4.5).set_trans(Tween.TRANS_SINE)


func _on_epilogue_finished() -> void:
	_ending_dialogue_active = false
	_start_ending_charge()


func _on_customer_served() -> void:
	customers_served += 1
	if horror_hud:
		horror_hud.set_store_open_status(true, customers_served, target_customers)


func _on_rule_violated(_rule_id: String, _penalty: float) -> void:
	rules_violated += 1


func _on_rule_survived(_rule_id: String, relief_sanity: float) -> void:
	rules_survived += 1
	var capped_relief: float = minf(relief_sanity, 2.0)
	SanityPacing.change_sanity(get_tree(), capped_relief)
	if horror_hud:
		horror_hud.show_warning("Regla respetada — lograste mantener la calma (+%d%% cordura)." % int(round(capped_relief)), false, 3.2)


func _process_sanity_dynamics(delta: float) -> void:
	if horror_hud == null or horror_hud.is_game_over:
		return
	var tree: SceneTree = get_tree()
	if tree.get_first_node_in_group("paranormal_manager") != null:
		return

	if _cached_open_sign == null or not is_instance_valid(_cached_open_sign):
		_cached_open_sign = tree.get_first_node_in_group("open_sign") as OpenSign
	var shift_started: bool = _blackout_triggered or (_cached_open_sign != null and _cached_open_sign.is_open)

	var in_darkness: bool = shift_started and power_lever != null and not power_lever.is_power_on
	if in_darkness:
		SanityPacing.change_sanity(tree, -SanityPacing.DARKNESS_DRAIN_PER_SEC * delta)
	elif not HorrorEventLock.is_busy() and SanityPacing.can_passively_recover(tree):
		SanityPacing.change_sanity(tree, SanityPacing.PASSIVE_REGEN_PER_SEC * delta)

	if horror_hud.get_current_sanity() <= 0.0 and not _sanity_attack_active and not horror_hud.is_game_over:
		_trigger_sanity_collapse_attack()


func _trigger_sanity_collapse_attack() -> void:
	if _sanity_attack_active:
		return
	_sanity_attack_active = true
	_shift_finished = true
	if storage_door_peek_event:
		storage_door_peek_event.disarm_climax_5am()
	if phone_dialogue:
		phone_dialogue.force_close(false, true)
	_trigger_ambient_light_flicker()

	if shadow_watcher and player is CharacterBody3D:
		if not shadow_watcher.player_killed.is_connected(_on_sanity_attack_killed):
			shadow_watcher.player_killed.connect(_on_sanity_attack_killed, CONNECT_ONE_SHOT)
		shadow_watcher.trigger_jumpscare(player as CharacterBody3D)
	else:
		_on_sanity_attack_killed()


func _on_sanity_attack_killed() -> void:
	if _audio_sting and _audio_sting.stream:
		_audio_sting.play()
	if horror_hud and not horror_hud.is_game_over:
		horror_hud.show_game_over("Tu cordura llegó a cero... el Ente Oscuro te alcanzó.")


func _process_low_sanity_micro_events(delta: float) -> void:
	var tree: SceneTree = get_tree()
	var current_sanity: float = SanityPacing.get_current_sanity(tree)
	if current_sanity >= 60.0:
		return

	_micro_event_timer -= delta * SanityPacing.get_cooldown_speed(tree)
	if _micro_event_timer > 0.0:
		return

	_micro_event_timer = _rng.randf_range(26.0, 44.0)
	if _rng.randf() < 0.62:
		_trigger_ambient_light_flicker()
	else:
		_trigger_ambient_fridge_pop()


func _trigger_ambient_light_flicker() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var panels: Array[LightPanel] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is LightPanel:
			panels.append(node as LightPanel)
		for child: Node in node.get_children():
			stack.append(child)
	if panels.is_empty():
		return
	panels.shuffle()
	var count: int = mini(_rng.randi_range(2, 4), panels.size())
	for i: int in count:
		panels[i]._start_flicker_burst()


func _trigger_ambient_fridge_pop() -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var closed_fridges: Array[Fridge] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Fridge and not (node as Fridge).is_door_open():
			closed_fridges.append(node as Fridge)
		for child: Node in node.get_children():
			stack.append(child)
	if closed_fridges.is_empty():
		return
	var chosen: Fridge = closed_fridges[_rng.randi_range(0, closed_fridges.size() - 1)]
	var inter: Interactable = chosen.get_node_or_null("Interactable") as Interactable
	if inter:
		inter.force_interact(null)
