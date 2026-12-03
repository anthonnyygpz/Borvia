class_name StorageDoorPeekEvent
extends Node3D

const EVENT_LOCK_ID: String = "storage_door_peek"

const INNER_STORAGE_MIN_X: float = -6.05
const INNER_STORAGE_MAX_X: float = 0.65
const INNER_STORAGE_MIN_Z: float = -3.95
const INNER_STORAGE_MAX_Z: float = 3.45
const TRIGGER_DEPTH_Z: float = -1.5

const CORRIDOR_MIN_X: float = -6.05
const CORRIDOR_MAX_X: float = 0.45
const CORRIDOR_MIN_Z: float = -5.75
const CORRIDOR_MAX_Z: float = -4.05

const STORE_RESET_X: float = 0.85

const PEEK_LOCAL_POS := Vector3(1.12, 0.0, -5.58)
const HIDDEN_LOCAL_POS := Vector3(1.22, 0.0, -6.22)
const LOOK_DOWN_HALLWAY_LOCAL := Vector3(-5.1, 0.0, -4.9)
const PEEK_LEAN_DEGREES: float = 16.0
const PEEK_CROUCH_OFFSET_Y: float = -0.30

const LOOK_DOT_THRESHOLD: float = 0.74
const MAX_SIGHT_DISTANCE: float = 11.0
const PROXIMITY_SCARE_DISTANCE: float = 2.35
const MAX_ACTIVE_DURATION: float = 75.0
const CLIMAX_MAX_ACTIVE_DURATION: float = 180.0
const REOPEN_DELAY_AFTER_CLOSE: float = 0.75

@export var shadow_watcher: ShadowEntity
@export var storage_door: InteriorDoor
@export var power_lever: PowerLever
@export var architecture_root: Node3D
@export var storage_door_slam_event: StorageDoorSlamEvent
@export var scare_sound: AudioStream
@export_range(0.0, 1.0, 0.05) var trigger_chance: float = 0.45
@export_range(10.0, 180.0, 5.0) var min_cooldown_seconds: float = 55.0

var _audio_scare: AudioStreamPlayer = null
var _cooldown_timer: float = 0.0
var _active: bool = false
var _active_timer: float = 0.0
var _spotted: bool = false
var _rolled_this_visit: bool = false
var _cached_player: CharacterBody3D = null
var _climax_5am_armed: bool = false
var _climax_5am_active: bool = false
var _reopen_timer: float = 0.0


func _ready() -> void:
	_audio_scare = AudioStreamPlayer.new()
	_audio_scare.name = "AudioStoragePeekScare"
	_audio_scare.stream = scare_sound
	_audio_scare.volume_db = 0.0
	_audio_scare.bus = &"SFX"
	add_child(_audio_scare)

	if shadow_watcher and not shadow_watcher.doorway_peek_finished.is_connected(_on_doorway_peek_finished):
		shadow_watcher.doorway_peek_finished.connect(_on_doorway_peek_finished)
	if storage_door and not storage_door.door_closed.is_connected(_on_storage_door_closed):
		storage_door.door_closed.connect(_on_storage_door_closed)
	if power_lever and not power_lever.power_restored.is_connected(_on_power_restored):
		power_lever.power_restored.connect(_on_power_restored)


func _exit_tree() -> void:
	if _active:
		HorrorEventLock.release(EVENT_LOCK_ID)


func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta * SanityPacing.get_cooldown_speed(get_tree()))

	_process_forced_door_reopen(delta)

	var player: CharacterBody3D = _get_player()
	if player == null:
		return

	if _active:
		_process_active_peek(delta, player)
		return

	var local_pos: Vector3 = _to_arch_local(player.global_position)
	if _climax_5am_armed:
		if power_lever != null and power_lever.is_power_on and _is_deep_in_storage(local_pos):
			_trigger_climax_5am_peek()
		return

	if local_pos.x > STORE_RESET_X:
		_rolled_this_visit = false
		return

	if _rolled_this_visit:
		return

	if _is_deep_in_storage(local_pos):
		_rolled_this_visit = true
		_try_trigger_visit_peek()


func arm_climax_5am() -> void:
	if _active:
		stop_event()
	if storage_door_slam_event:
		storage_door_slam_event.suppress_for_climax()
	_climax_5am_armed = true
	_climax_5am_active = false
	_reopen_timer = 0.0
	_cooldown_timer = 0.0


func disarm_climax_5am() -> void:
	_climax_5am_armed = false
	_climax_5am_active = false
	_reopen_timer = 0.0
	stop_event()


func _should_keep_door_open() -> bool:
	return _climax_5am_armed or _climax_5am_active


func _on_storage_door_closed() -> void:
	if _should_keep_door_open():
		_reopen_timer = REOPEN_DELAY_AFTER_CLOSE


func _on_power_restored(_player: Node3D) -> void:
	if _climax_5am_armed:
		_trigger_climax_5am_peek()


func _process_forced_door_reopen(delta: float) -> void:
	if _reopen_timer <= 0.0:
		return
	_reopen_timer = maxf(0.0, _reopen_timer - delta)
	if _reopen_timer <= 0.0 and _should_keep_door_open() and storage_door and not storage_door.is_open:
		storage_door.open_for_peek(true)


func _trigger_climax_5am_peek() -> void:
	_climax_5am_armed = false
	_climax_5am_active = true
	_reopen_timer = 0.0
	if storage_door and not storage_door.is_open:
		storage_door.open_for_peek(true)
	if trigger_now(true):
		_active_timer = CLIMAX_MAX_ACTIVE_DURATION
	else:
		_climax_5am_active = false


func trigger_now(bypass_restrictions: bool = true) -> bool:
	if _active or shadow_watcher == null:
		return false
	if not bypass_restrictions:
		if _cooldown_timer > 0.0:
			return false
		if storage_door_slam_event and storage_door_slam_event.is_pending_slam():
			return false
		if not shadow_watcher.visible or shadow_watcher.current_state != ShadowEntity.State.MOUNTAIN_WATCH:
			return false
		if not HorrorEventLock.try_acquire(EVENT_LOCK_ID):
			return false
	else:
		HorrorEventLock.force_acquire(EVENT_LOCK_ID)

	var peek_world: Vector3 = _to_arch_world(PEEK_LOCAL_POS)
	var hidden_world: Vector3 = _to_arch_world(HIDDEN_LOCAL_POS)
	var look_world: Vector3 = _to_arch_world(LOOK_DOWN_HALLWAY_LOCAL)

	if not shadow_watcher.start_doorway_peek(
		peek_world,
		hidden_world,
		look_world,
		PEEK_LEAN_DEGREES,
		PEEK_CROUCH_OFFSET_Y,
	):
		HorrorEventLock.release(EVENT_LOCK_ID)
		return false

	if storage_door and not storage_door.is_open:
		storage_door.open_for_peek()

	_active = true
	_spotted = false
	_active_timer = MAX_ACTIVE_DURATION
	return true


func stop_event() -> void:
	if not _active:
		return
	_climax_5am_active = false
	_reopen_timer = 0.0
	if shadow_watcher and shadow_watcher.is_doorway_peeking():
		shadow_watcher.cancel_doorway_peek()
	else:
		_active = false
		_spotted = false
		HorrorEventLock.release(EVENT_LOCK_ID)


func _try_trigger_visit_peek() -> void:
	if _cooldown_timer > 0.0:
		return
	if storage_door_slam_event and storage_door_slam_event.is_pending_slam():
		return
	if shadow_watcher == null or not shadow_watcher.visible:
		return
	if shadow_watcher.current_state != ShadowEntity.State.MOUNTAIN_WATCH:
		return
	var effective_chance: float = SanityPacing.get_escalated_chance(get_tree(), trigger_chance, 0.85)
	if randf() > effective_chance:
		return
	trigger_now(false)


func _process_active_peek(delta: float, player: CharacterBody3D) -> void:
	if shadow_watcher == null or not shadow_watcher.is_doorway_peeking():
		_active = false
		_spotted = false
		_climax_5am_active = false
		_reopen_timer = 0.0
		HorrorEventLock.release(EVENT_LOCK_ID)
		return

	if _spotted:
		return

	_active_timer -= delta
	if _active_timer <= 0.0:
		_spotted = true
		shadow_watcher.retract_doorway_peek(false, 0.0, 0.25)
		return

	if _is_player_seeing_entity(player):
		_trigger_scare_and_retract()


func _trigger_scare_and_retract() -> void:
	_spotted = true
	_cooldown_timer = min_cooldown_seconds
	SanityPacing.change_sanity(get_tree(), -8.0)
	if _audio_scare and _audio_scare.stream:
		_audio_scare.pitch_scale = randf_range(0.92, 1.04)
		_audio_scare.play()
	if shadow_watcher:
		shadow_watcher.retract_doorway_peek(true, 0.09, 0.22)


func _is_player_seeing_entity(player: CharacterBody3D) -> bool:
	var local_pos: Vector3 = _to_arch_local(player.global_position)
	if not _is_in_corridor(local_pos):
		return false

	var cam: Camera3D = player.get_node_or_null("Camera3D") as Camera3D
	if cam == null:
		return false

	var head_pos: Vector3 = shadow_watcher.get_head_world_position()
	var to_head: Vector3 = head_pos - cam.global_position
	var dist: float = to_head.length()
	if dist > MAX_SIGHT_DISTANCE:
		return false

	if dist <= PROXIMITY_SCARE_DISTANCE:
		return _has_clear_line_of_sight(cam.global_position, head_pos, player)

	var forward: Vector3 = -cam.global_transform.basis.z.normalized()
	if forward.dot(to_head.normalized()) < LOOK_DOT_THRESHOLD:
		return false

	return _has_clear_line_of_sight(cam.global_position, head_pos, player)


func _has_clear_line_of_sight(from_pos: Vector3, to_pos: Vector3, player: CharacterBody3D) -> bool:
	var world: World3D = get_world_3d()
	if world == null:
		return true
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pos, to_pos)
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _on_doorway_peek_finished(_was_seen: bool) -> void:
	_active = false
	_spotted = false
	_climax_5am_active = false
	_reopen_timer = 0.0
	HorrorEventLock.release(EVENT_LOCK_ID)


func _is_deep_in_storage(local_pos: Vector3) -> bool:
	return (
		local_pos.x >= INNER_STORAGE_MIN_X
		and local_pos.x <= INNER_STORAGE_MAX_X
		and local_pos.z >= TRIGGER_DEPTH_Z
		and local_pos.z <= INNER_STORAGE_MAX_Z
	)


func _is_in_corridor(local_pos: Vector3) -> bool:
	return (
		local_pos.x >= CORRIDOR_MIN_X
		and local_pos.x <= CORRIDOR_MAX_X
		and local_pos.z >= CORRIDOR_MIN_Z
		and local_pos.z <= CORRIDOR_MAX_Z
	)


func _to_arch_local(world_pos: Vector3) -> Vector3:
	if architecture_root != null:
		return architecture_root.to_local(world_pos)
	return world_pos


func _to_arch_world(local_pos: Vector3) -> Vector3:
	if architecture_root != null:
		return architecture_root.to_global(local_pos)
	return local_pos


func _get_player() -> CharacterBody3D:
	if is_instance_valid(_cached_player):
		return _cached_player
	_cached_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	return _cached_player
