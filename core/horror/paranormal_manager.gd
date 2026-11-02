class_name ParanormalManager
extends Node3D

signal sanity_changed(current_sanity: float)
signal rule_violated(rule_id: String, penalty: float)
signal event_3am_started
signal event_3am_completed(survived_cleanly: bool)
signal anomaly_triggered(anomaly_name: String)

const STORAGE_ROOM_MIN_X: float = 0.25
const CRITICAL_SANITY_THRESHOLD: float = 12.0

@export var initial_sanity: float = 100.0
@export var real_seconds_per_game_minute: float = 0.65
@export var storage_wait_required_seconds: float = 9.0
@export var fridge_close_deadline_seconds: float = 15.0
@export var min_behind_apparition_cooldown: float = 75.0
@export var max_behind_apparition_cooldown: float = 140.0
@export var max_behind_apparitions_per_shift: int = 2

var sanity: float = 100.0
var game_minutes: float = 0.0
var is_3am_event_active: bool = false
var has_3am_triggered: bool = false
var is_hunt_active: bool = false
var is_player_dead: bool = false

var level_node: Node3D = null
var player: CharacterBody3D = null
var buyer: Buyer = null
var double_door: DoubleDoor = null
var power_lever: PowerLever = null
var shadow_entity: ShadowEntity = null
var horror_hud: HorrorHUD = null
var fridge_doors: Array[Node3D] = []
var dispensers: Array[Node3D] = []

var _anomaly_timer: float = 20.0
var _storage_wait_timer: float = 0.0
var _outside_storage_timer: float = 0.0
var _fridge_anomaly_timer: float = 0.0
var _phantom_steps_timer: float = 0.0
var _phantom_steps_grace_timer: float = 0.0
var _phantom_steps_run_accum: float = 0.0
var _phantom_steps_calm_accum: float = 0.0
var _phantom_steps_violated: bool = false
var _dispenser_forbidden_timer: float = 0.0
var _anomalous_buyer_dismiss_timer: float = 0.0
var _behind_apparition_cooldown: float = 85.0
var _behind_apparitions_count: int = 0
var _last_death_reason: String = "Tu cordura se agotó en el turno de madrugada."

var _audio_knocks: AudioStreamPlayer3D = null
var _audio_phantom_steps: AudioStreamPlayer3D = null
var _audio_dispenser_ghost: AudioStreamPlayer3D = null
var _audio_sting: AudioStreamPlayer = null

const STORE_STALK_SPOTS: Array[Vector3] = [
	Vector3(-12.5, 0.0, 2.6),
	Vector3(-8.2, 0.0, 2.6),
	Vector3(-12.5, 0.0, 14.5),
	Vector3(-5.8, 0.0, 14.8),
	Vector3(-14.2, 0.0, 11.8),
]


func _ready() -> void:
	add_to_group("paranormal_manager")
	sanity = clampf(initial_sanity, 0.0, 100.0)
	_setup_audio_nodes()
	call_deferred("_bind_scene_references")


func _setup_audio_nodes() -> void:
	var knock_stream: AudioStream = load("res://assets/audio/door_fridge_close.wav") as AudioStream
	var step_stream: AudioStream = load("res://assets/audio/player/footsteps-sound.wav") as AudioStream
	var croquet_stream: AudioStream = load("res://assets/audio/croquets.wav") as AudioStream

	_audio_knocks = AudioStreamPlayer3D.new()
	_audio_knocks.name = "AudioKnocks"
	_audio_knocks.stream = knock_stream
	_audio_knocks.volume_db = 8.0
	_audio_knocks.max_distance = 35.0
	_audio_knocks.bus = &"SFX"
	add_child(_audio_knocks)

	_audio_phantom_steps = AudioStreamPlayer3D.new()
	_audio_phantom_steps.name = "AudioPhantomSteps"
	_audio_phantom_steps.stream = step_stream
	_audio_phantom_steps.volume_db = 7.0
	_audio_phantom_steps.max_distance = 20.0
	_audio_phantom_steps.bus = &"SFX"
	add_child(_audio_phantom_steps)

	_audio_dispenser_ghost = AudioStreamPlayer3D.new()
	_audio_dispenser_ghost.name = "AudioDispenserGhost"
	_audio_dispenser_ghost.stream = croquet_stream
	_audio_dispenser_ghost.volume_db = 5.0
	_audio_dispenser_ghost.max_distance = 25.0
	_audio_dispenser_ghost.bus = &"SFX"
	add_child(_audio_dispenser_ghost)

	_audio_sting = AudioStreamPlayer.new()
	_audio_sting.name = "AudioHorrorSting"
	_audio_sting.stream = knock_stream
	_audio_sting.volume_db = 2.0
	_audio_sting.pitch_scale = 0.38
	_audio_sting.bus = &"SFX"
	add_child(_audio_sting)


func _bind_scene_references() -> void:
	level_node = get_parent() as Node3D
	if not level_node:
		return

	player = level_node.get_node_or_null("Entities/Player") as CharacterBody3D
	buyer = level_node.get_node_or_null("Entities/Buyer") as Buyer
	double_door = level_node.get_node_or_null("Architecture/Entrance/Doors/DoubleDoor") as DoubleDoor
	if not double_door:
		double_door = level_node.get_node_or_null("Props/Doors/DoubleDoor") as DoubleDoor
	power_lever = level_node.get_node_or_null("Props/PowerLever") as PowerLever
	shadow_entity = level_node.get_node_or_null("Entities/ShadowEntity") as ShadowEntity
	horror_hud = level_node.get_node_or_null("HorrorHUD") as HorrorHUD

	var fridges_root: Node = level_node.get_node_or_null("Props/FridgeDoors")
	if fridges_root:
		for child: Node in fridges_root.get_children():
			if child is Node3D:
				fridge_doors.append(child as Node3D)

	var dispensers_root: Node = level_node.get_node_or_null("Props/Dispensers")
	if dispensers_root:
		for child: Node in dispensers_root.get_children():
			if child is Node3D:
				dispensers.append(child as Node3D)
				var inter: Interactable = child.get_node_or_null("Interactable") as Interactable
				if inter and not inter.interaction_executed.is_connected(_on_dispenser_interacted):
					inter.interaction_executed.connect(_on_dispenser_interacted)

	if level_node.has_signal("power_restored_event"):
		level_node.connect("power_restored_event", _on_level_power_restored)

	if double_door:
		if not double_door.window_opened.is_connected(_on_window_opened):
			double_door.window_opened.connect(_on_window_opened)
		if not double_door.window_closed.is_connected(_on_window_closed):
			double_door.window_closed.connect(_on_window_closed)

	if buyer and not buyer.anomalous_order_delivered.is_connected(_on_anomalous_order_delivered):
		buyer.anomalous_order_delivered.connect(_on_anomalous_order_delivered)

	if shadow_entity:
		if not shadow_entity.sanity_drain_requested.is_connected(_on_entity_sanity_drain):
			shadow_entity.sanity_drain_requested.connect(_on_entity_sanity_drain)
		if not shadow_entity.behind_peek_vanished.is_connected(_on_behind_peek_vanished):
			shadow_entity.behind_peek_vanished.connect(_on_behind_peek_vanished)
		if not shadow_entity.player_killed.is_connected(_on_player_killed_by_entity):
			shadow_entity.player_killed.connect(_on_player_killed_by_entity)

	if horror_hud:
		horror_hud.update_sanity(sanity)
		horror_hud.update_clock(get_formatted_time(), false)
		horror_hud.show_warning("Lee las reglas del turno con [TAB] o en la nota del mostrador.", false, 6.0)

	_behind_apparition_cooldown = randf_range(min_behind_apparition_cooldown, max_behind_apparition_cooldown)
	_schedule_next_anomaly()


func _process(delta: float) -> void:
	if is_player_dead:
		return

	_update_clock(delta)
	_process_3am_event(delta)
	_process_active_anomalies(delta)
	_process_behind_apparition(delta)
	_process_anomaly_scheduler(delta)
	_process_passive_sanity(delta)


func _update_clock(delta: float) -> void:
	if real_seconds_per_game_minute > 0.0:
		game_minutes = minf(game_minutes + (delta / real_seconds_per_game_minute), 360.0)

	if not has_3am_triggered and game_minutes >= 180.0:
		start_3am_event()

	if horror_hud:
		horror_hud.update_clock(get_formatted_time(), is_3am_event_active)


func get_formatted_time() -> String:
	var total_mins: int = int(floor(game_minutes))
	var hour_offset: int = int(total_mins / 60.0)
	var minute: int = total_mins % 60
	var display_hour: int = 12 if hour_offset == 0 else hour_offset
	return "%02d:%02d AM" % [display_hour, minute]


func start_3am_event() -> void:
	if is_3am_event_active or is_player_dead:
		return
	has_3am_triggered = true
	is_3am_event_active = true
	_storage_wait_timer = 0.0
	_outside_storage_timer = 0.0

	_play_door_knocks()

	if level_node and level_node.has_method("trigger_blackout"):
		level_node.call("trigger_blackout")

	if shadow_entity and player and shadow_entity.current_state == ShadowEntity.State.HIDDEN:
		var outside_door_pos: Vector3 = Vector3(-16.5, 0.0, 8.48)
		shadow_entity.spawn_stalking(outside_door_pos, player, 14.0)

	if horror_hud:
		horror_hud.update_clock(get_formatted_time(), true)
		horror_hud.show_warning(
			"¡SON LAS 3:00 AM! Tocaron la puerta y se fue la luz. ¡NO atiendas, ve al almacén y espera a que la luz vuelva sola!",
			true,
			8.0
		)

	event_3am_started.emit()


func _process_3am_event(delta: float) -> void:
	if not is_3am_event_active:
		return

	if is_player_in_storage_room():
		_storage_wait_timer += delta
		_outside_storage_timer = maxf(0.0, _outside_storage_timer - delta)
		if _storage_wait_timer >= storage_wait_required_seconds:
			_complete_3am_event_safely()
	else:
		_outside_storage_timer += delta
		if _outside_storage_timer >= 10.0:
			reduce_sanity(
				5.5 * delta,
				"¡Regla #1! ¡Esconde en el almacén trasero, no te quedes en la tienda a las 3:00 AM!",
				false
			)


func _complete_3am_event_safely() -> void:
	if not is_3am_event_active:
		return
	is_3am_event_active = false
	if shadow_entity and shadow_entity.current_state == ShadowEntity.State.STALKING:
		shadow_entity.hide_entity()
	if level_node and level_node.has_method("auto_restore_power"):
		level_node.call("auto_restore_power")
	if horror_hud:
		horror_hud.update_clock(get_formatted_time(), false)
		horror_hud.show_warning("Las luces se encendieron solas. Sobreviviste a la Regla de las 3:00 AM.", false, 5.0)
	event_3am_completed.emit(true)


func is_player_in_storage_room() -> bool:
	if not player:
		return false
	return player.global_position.x > STORAGE_ROOM_MIN_X


func _on_level_power_restored(by_player: Node3D) -> void:
	if not is_3am_event_active:
		return

	if by_player != null:
		is_3am_event_active = false
		_last_death_reason = "Encendiste la palanca de luz tú mismo durante el evento de las 3:00 AM (Regla #1)."
		reduce_sanity(
			35.0,
			"¡ROMPISTE LA REGLA #1! Encendiste la palanca tú mismo a las 3:00 AM (-35% Cordura)",
			true
		)
		rule_violated.emit("rule_3am_blackout", 35.0)
		if shadow_entity and player and shadow_entity.current_state == ShadowEntity.State.HIDDEN:
			shadow_entity.spawn_stalking(Vector3(2.2, 0.0, 9.2), player, 9.0)
		event_3am_completed.emit(false)


func _on_window_opened() -> void:
	if is_3am_event_active:
		_last_death_reason = "Abriste la ventanilla cuando tocaron a las 3:00 AM (Regla #1)."
		reduce_sanity(
			35.0,
			"¡ROMPISTE LA REGLA #1! Nunca abras la ventanilla a las 3:00 AM (-35% Cordura)",
			true
		)
		rule_violated.emit("rule_3am_blackout", 35.0)


func _on_window_closed() -> void:
	if buyer and buyer.is_anomalous and buyer.is_at_door:
		_anomalous_buyer_dismiss_timer = 1.8
		if horror_hud:
			horror_hud.show_warning("Cerraste la ventanilla a tiempo. El Cliente Sombra se retira...", false, 4.0)


func _on_anomalous_order_delivered() -> void:
	_last_death_reason = "Le entregaste un pedido al Cliente Sombra con ojos rojos (Regla #2)."
	reduce_sanity(
		28.0,
		"¡ROMPISTE LA REGLA #2! Le entregaste productos al Cliente Sombra (-28% Cordura)",
		true
	)
	rule_violated.emit("rule_anomalous_buyer", 28.0)


func _on_dispenser_interacted(_interactor: Node3D) -> void:
	if _dispenser_forbidden_timer > 0.0:
		_dispenser_forbidden_timer = 0.0
		_last_death_reason = "Tomaste croquetas después de que el dispensador se activara solo (Regla #6)."
		reduce_sanity(
			18.0,
			"¡ROMPISTE LA REGLA #6! Tocaste el dispensador tras activarse solo (-18% Cordura)",
			true
		)
		rule_violated.emit("rule_dispenser_whisper", 18.0)


func _on_entity_sanity_drain(amount: float, reason: String) -> void:
	_last_death_reason = "Miraste fijamente al Ente Oscuro con la linterna encendida (Regla #5)."
	reduce_sanity(amount, reason, false)


func _on_behind_peek_vanished(was_seen: bool) -> void:
	if not was_seen:
		return
	if level_node and level_node.has_method("trigger_paranormal_flicker"):
		level_node.call("trigger_paranormal_flicker")
	reduce_sanity(6.0, "Alguien estaba parado justo detrás de ti...", false)


func _process_behind_apparition(delta: float) -> void:
	if is_3am_event_active or is_hunt_active:
		return
	if _behind_apparitions_count >= max_behind_apparitions_per_shift:
		return
	if not player or not shadow_entity or shadow_entity.current_state != ShadowEntity.State.HIDDEN:
		return

	_behind_apparition_cooldown -= delta
	if _behind_apparition_cooldown > 0.0:
		return

	var horiz_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var in_main_store: bool = player.global_position.x > -14.8 and player.global_position.x < 0.0
	if horiz_speed > 1.8 and in_main_store:
		if randf() < 0.25:
			trigger_behind_player_apparition()
		else:
			_behind_apparition_cooldown = randf_range(18.0, 32.0)


func trigger_behind_player_apparition() -> bool:
	if not player or not shadow_entity:
		return false
	if shadow_entity.current_state != ShadowEntity.State.HIDDEN:
		return false

	_behind_apparitions_count += 1
	_behind_apparition_cooldown = randf_range(
		min_behind_apparition_cooldown * 1.25,
		max_behind_apparition_cooldown * 1.35
	)
	shadow_entity.spawn_behind_player(player, 1.95, 7.5)
	anomaly_triggered.emit("behind_peek")
	return true


func _process_active_anomalies(delta: float) -> void:
	if _anomalous_buyer_dismiss_timer > 0.0:
		_anomalous_buyer_dismiss_timer -= delta
		if _anomalous_buyer_dismiss_timer <= 0.0 and buyer and buyer.is_anomalous:
			buyer.dismiss_anomalous_buyer()

	if _fridge_anomaly_timer > 0.0:
		if not _any_fridge_door_open():
			_fridge_anomaly_timer = 0.0
			if horror_hud:
				horror_hud.show_warning("Cerraste los refrigeradores a tiempo.", false, 3.5)
		else:
			_fridge_anomaly_timer -= delta
			if _fridge_anomaly_timer <= 0.0:
				_last_death_reason = "Dejaste las puertas de los refrigeradores abiertas tras abrirse solas (Regla #3)."
				reduce_sanity(
					20.0,
					"¡ROMPISTE LA REGLA #3! No cerraste los refrigeradores antes de 15 segundos (-20% Cordura)",
					true
				)
				rule_violated.emit("rule_fridge_doors", 20.0)

	if _phantom_steps_timer > 0.0:
		_phantom_steps_timer -= delta
		if _phantom_steps_grace_timer > 0.0:
			_phantom_steps_grace_timer -= delta

		if player and _audio_phantom_steps:
			var back_dir: Vector3 = player.global_transform.basis.z.normalized()
			_audio_phantom_steps.global_position = player.global_position + back_dir * 1.4 + Vector3(0, 0.3, 0)
			var is_sprinting: bool = Input.is_action_pressed("run") and Vector2(player.velocity.x, player.velocity.z).length() > 5.5

			if is_sprinting:
				_phantom_steps_calm_accum = 0.0
				if _phantom_steps_grace_timer <= 0.0:
					_phantom_steps_run_accum += delta
					if not _phantom_steps_violated and _phantom_steps_run_accum >= 1.1:
						_phantom_steps_violated = true
						_phantom_steps_timer = 0.0
						_audio_phantom_steps.stop()
						_last_death_reason = "Seguiste corriendo sin parar al escuchar los pasos fantasma detrás de ti (Regla #4)."
						reduce_sanity(
							10.0,
							"¡ROMPISTE LA REGLA #4! Seguiste corriendo cuando había pasos detrás de ti (-10% Cordura)",
							true
						)
						rule_violated.emit("rule_phantom_steps", 10.0)
			else:
				_phantom_steps_run_accum = maxf(0.0, _phantom_steps_run_accum - delta * 2.0)
				_phantom_steps_calm_accum += delta
				if _phantom_steps_calm_accum >= 1.6:
					_phantom_steps_timer = 0.0
					_audio_phantom_steps.stop()
					if horror_hud:
						horror_hud.show_warning("Dejaste de correr a tiempo. Los pasos detrás de ti desaparecieron.", false, 3.0)

		if _phantom_steps_timer <= 0.0 and _audio_phantom_steps:
			_audio_phantom_steps.stop()

	if _dispenser_forbidden_timer > 0.0:
		_dispenser_forbidden_timer -= delta


func _process_anomaly_scheduler(delta: float) -> void:
	if is_3am_event_active or is_hunt_active:
		return
	_anomaly_timer -= delta
	if _anomaly_timer <= 0.0:
		trigger_random_anomaly()
		_schedule_next_anomaly()


func _schedule_next_anomaly() -> void:
	_anomaly_timer = get_anomaly_interval_for_sanity(sanity)


func get_anomaly_interval_for_sanity(current_sanity: float) -> float:
	if current_sanity >= 75.0:
		return randf_range(22.0, 32.0)
	if current_sanity >= 50.0:
		return randf_range(13.0, 20.0)
	if current_sanity >= 25.0:
		return randf_range(6.5, 11.5)
	return randf_range(3.5, 6.5)


func trigger_random_anomaly(forced_index: int = -1) -> String:
	var choice: int = forced_index
	if choice < 0:
		if sanity < 45.0 and randf() < 0.42:
			choice = 2
		else:
			choice = randi_range(0, 5)

	match choice:
		0:
			_anomaly_open_fridge_doors()
			anomaly_triggered.emit("fridge_doors")
			return "fridge_doors"
		1:
			_anomaly_phantom_footsteps()
			anomaly_triggered.emit("phantom_steps")
			return "phantom_steps"
		2:
			_anomaly_shadow_stalker()
			anomaly_triggered.emit("shadow_stalker")
			return "shadow_stalker"
		3:
			_anomaly_corrupt_buyer()
			anomaly_triggered.emit("anomalous_buyer")
			return "anomalous_buyer"
		4:
			_anomaly_dispenser_ghost()
			anomaly_triggered.emit("dispenser_ghost")
			return "dispenser_ghost"
		_:
			_anomaly_window_and_knocks()
			anomaly_triggered.emit("window_knocks")
			return "window_knocks"


func _anomaly_open_fridge_doors() -> void:
	if fridge_doors.is_empty():
		return
	var closed_doors: Array[Node3D] = []
	for door: Node3D in fridge_doors:
		if not _is_fridge_door_open(door):
			closed_doors.append(door)

	if closed_doors.is_empty():
		return

	closed_doors.shuffle()
	var count_to_open: int = mini(randi_range(1, 3), closed_doors.size())
	for i: int in range(count_to_open):
		var inter: Interactable = closed_doors[i].get_node_or_null("Interactable") as Interactable
		if inter:
			inter.force_interact(null)

	_fridge_anomaly_timer = fridge_close_deadline_seconds
	if level_node and level_node.has_method("trigger_paranormal_flicker"):
		level_node.call("trigger_paranormal_flicker")
	if horror_hud:
		horror_hud.show_warning("Se abrieron puertas del refrigerador solas... ¡Ciérralas antes de 15s! (Regla #3)", false, 5.5)


func _anomaly_phantom_footsteps() -> void:
	if not player or not _audio_phantom_steps:
		return
	_phantom_steps_timer = 5.5
	_phantom_steps_grace_timer = 2.2
	_phantom_steps_run_accum = 0.0
	_phantom_steps_calm_accum = 0.0
	_phantom_steps_violated = false
	_audio_phantom_steps.pitch_scale = 0.6
	_audio_phantom_steps.play()
	if horror_hud:
		horror_hud.show_warning("Escuchas pasos pesados detrás de ti... Suelta [Shift] y camina normal (Regla #4)", false, 4.5)


func _anomaly_shadow_stalker() -> void:
	if not shadow_entity or not player:
		return
	if shadow_entity.current_state != ShadowEntity.State.HIDDEN:
		return

	var best_spot: Vector3 = STORE_STALK_SPOTS[0]
	var max_dist: float = -1.0
	for spot: Vector3 in STORE_STALK_SPOTS:
		var d: float = spot.distance_to(player.global_position)
		if d > 4.5 and d > max_dist:
			max_dist = d
			best_spot = spot

	shadow_entity.spawn_stalking(best_spot, player, 10.0)
	if level_node and level_node.has_method("trigger_paranormal_flicker"):
		level_node.call("trigger_paranormal_flicker")
	if horror_hud:
		horror_hud.show_warning("Hay una presencia oscura en la tienda... ¡Apaga tu linterna [F] y no la mires! (Regla #5)", true, 5.5)


func _anomaly_corrupt_buyer() -> void:
	if not buyer:
		_anomaly_window_and_knocks()
		return
	buyer.set_anomalous(true)
	_play_door_knocks()
	if horror_hud:
		horror_hud.show_warning("Un cliente completamente negro se acerca a la ventanilla... (Regla #2)", true, 5.5)


func _anomaly_dispenser_ghost() -> void:
	if dispensers.is_empty():
		return
	var target_disp: Node3D = dispensers.pick_random()
	if _audio_dispenser_ghost:
		_audio_dispenser_ghost.global_position = target_disp.global_position + Vector3(0, 0.5, 0)
		_audio_dispenser_ghost.pitch_scale = 0.72
		_audio_dispenser_ghost.play()
	_dispenser_forbidden_timer = 10.0
	if horror_hud:
		horror_hud.show_warning("El dispensador de croquetas se activó solo... ¡No agarres croquetas por 10s! (Regla #6)", false, 5.5)


func _anomaly_window_and_knocks() -> void:
	_play_door_knocks()
	if double_door and not double_door.is_open:
		double_door.open_window()
	if level_node and level_node.has_method("trigger_paranormal_flicker"):
		level_node.call("trigger_paranormal_flicker")
	if horror_hud:
		horror_hud.show_warning("Golpearon el cristal y la ventanilla se abrió sola...", false, 4.5)


func _play_door_knocks() -> void:
	if not _audio_knocks:
		return
	var door_pos: Vector3 = double_door.global_position if double_door else Vector3(-15.7, 1.4, 8.48)
	_audio_knocks.global_position = door_pos + Vector3(0, 1.3, 0)
	_audio_knocks.pitch_scale = 0.48
	_audio_knocks.play()


func _is_fridge_door_open(door_node: Node3D) -> bool:
	if not door_node:
		return false
	var rot_comp: RotateComponent = door_node.get_node_or_null("Interactable/RotateComponent") as RotateComponent
	return rot_comp != null and rot_comp.is_rotated


func _any_fridge_door_open() -> bool:
	for door: Node3D in fridge_doors:
		if _is_fridge_door_open(door):
			return true
	return false


func _process_passive_sanity(delta: float) -> void:
	if is_3am_event_active or is_hunt_active or _fridge_anomaly_timer > 0.0:
		return
	var is_blackout_now: bool = false
	if level_node and "is_blackout" in level_node:
		is_blackout_now = bool(level_node.get("is_blackout"))

	if is_blackout_now:
		reduce_sanity(0.65 * delta, "", false)
	elif sanity > CRITICAL_SANITY_THRESHOLD and sanity < 100.0:
		sanity = minf(100.0, sanity + 0.3 * delta)
		if horror_hud:
			horror_hud.update_sanity(sanity)


func reduce_sanity(amount: float, reason: String = "", play_sting: bool = true) -> void:
	if is_player_dead or amount <= 0.0:
		return
	sanity = clampf(sanity - amount, 0.0, 100.0)
	sanity_changed.emit(sanity)

	if horror_hud:
		horror_hud.update_sanity(sanity)
		if not reason.is_empty():
			horror_hud.show_warning(reason, true, 5.5)

	if play_sting and _audio_sting:
		_audio_sting.play()

	if sanity <= CRITICAL_SANITY_THRESHOLD and not is_hunt_active:
		_trigger_fatal_attack()


func _trigger_fatal_attack() -> void:
	if is_hunt_active or is_player_dead:
		return
	is_hunt_active = true

	if level_node and level_node.has_method("trigger_blackout"):
		level_node.call("trigger_blackout")

	if horror_hud:
		horror_hud.show_warning("¡TU CORDURA CAYÓ DEMASIADO BAJO! EL ENTE OSCURO VIENE POR TI...", true, 6.0)

	if shadow_entity and player:
		var spawn_pos: Vector3 = STORE_STALK_SPOTS[0]
		if player.global_position.x > STORAGE_ROOM_MIN_X:
			spawn_pos = Vector3(0.5, 0.0, 9.0)
		else:
			var forward: Vector3 = -player.global_transform.basis.z.normalized()
			spawn_pos = player.global_position + forward * 6.5
			spawn_pos.y = 0.0
		shadow_entity.start_hunt(spawn_pos, player)
	else:
		_on_player_killed_by_entity()


func _on_player_killed_by_entity() -> void:
	if is_player_dead:
		return
	is_player_dead = true
	is_hunt_active = false
	if horror_hud:
		horror_hud.show_game_over(_last_death_reason)
