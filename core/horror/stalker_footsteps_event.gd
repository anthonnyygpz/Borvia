class_name StalkerFootstepsEvent
extends Node3D

@export var footstep_sound: AudioStream
@export var min_cooldown: float = 40.0
@export var max_cooldown: float = 95.0
@export var start_distance: float = 6.2
@export var catch_distance: float = 0.85
@export var walk_approach_speed: float = 0.55
@export var run_approach_speed: float = 1.25
@export var max_event_duration: float = 38.0

var _audio_step: AudioStreamPlayer3D = null
var _rng := RandomNumberGenerator.new()
var _cooldown_timer: float = 0.0
var _is_active: bool = false
var _event_elapsed: float = 0.0
var _stalker_distance: float = 6.2
var _stalker_world_pos: Vector3 = Vector3.ZERO
var _step_timer: float = 0.0
var _resume_grace_timer: float = 0.0
var _last_pitch: float = 0.88
var _foot_side: float = 1.0
var _was_looking_back: bool = false
var _was_player_moving: bool = false
var _trailing_step_timer: float = -1.0


func _ready() -> void:
	_rng.randomize()
	_audio_step = AudioStreamPlayer3D.new()
	_audio_step.name = "AudioStalkerStep"
	_audio_step.stream = footstep_sound
	_audio_step.max_distance = 14.0
	_audio_step.unit_size = 2.6
	_audio_step.bus = &"SFX"
	add_child(_audio_step)
	_cooldown_timer = _rng.randf_range(min_cooldown * 0.65, max_cooldown * 0.8)


func _physics_process(delta: float) -> void:
	var player: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player == null:
		return

	var horiz_speed: float = Vector2(player.velocity.x, player.velocity.z).length()
	var is_moving: bool = player.is_on_floor() and horiz_speed > 0.35
	var is_running: bool = horiz_speed > 3.0

	if not _is_active:
		if HorrorEventLock.is_busy():
			return
		var open_sign: OpenSign = get_tree().get_first_node_in_group("open_sign") as OpenSign
		if open_sign != null and not open_sign.is_open:
			return
		if is_moving:
			_cooldown_timer -= delta * SanityPacing.get_cooldown_speed(get_tree())
			if _cooldown_timer <= 0.0:
				start_event(player, false)
		return

	_event_elapsed += delta
	if _event_elapsed >= max_event_duration:
		stop_event()
		return

	var forward: Vector3 = _horizontal_forward(player)
	var to_stalker: Vector3 = _stalker_world_pos - player.global_position
	to_stalker.y = 0.0
	var looking_back: bool = to_stalker.length_squared() > 0.01 and forward.dot(to_stalker.normalized()) > 0.35

	if looking_back:
		if not _was_looking_back:
			_was_looking_back = true
			_trailing_step_timer = -1.0
			if _audio_step and _audio_step.playing:
				_audio_step.stop()
		_resume_grace_timer = 0.45
		return

	if _was_looking_back:
		_was_looking_back = false

	if _resume_grace_timer > 0.0:
		_resume_grace_timer -= delta
		return

	if is_moving:
		_was_player_moving = true
		_trailing_step_timer = -1.0

		var approach: float = run_approach_speed if is_running else walk_approach_speed
		_stalker_distance -= approach * delta
		if _stalker_distance <= catch_distance:
			_update_stalker_position(player, forward)
			_play_step(is_running, true)
			SanityPacing.change_sanity(get_tree(), -6.0)
			stop_event()
			return

		_update_stalker_position(player, forward)
		_step_timer -= delta
		if _step_timer <= 0.0:
			_play_step(is_running, false)
			var base_interval: float = 0.24 if is_running else 0.46
			_step_timer = base_interval * _rng.randf_range(0.92, 1.08)
	else:
		if _was_player_moving:
			_was_player_moving = false
			_trailing_step_timer = 0.32
		if _trailing_step_timer > 0.0:
			_trailing_step_timer -= delta
			if _trailing_step_timer <= 0.0:
				_play_step(false, false)


func _exit_tree() -> void:
	HorrorEventLock.release("stalker_footsteps")


func start_event(player: CharacterBody3D = null, force: bool = true) -> void:
	var target_player: CharacterBody3D = player
	if target_player == null:
		target_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if target_player == null:
		return
	if force:
		HorrorEventLock.force_acquire("stalker_footsteps")
	elif not HorrorEventLock.try_acquire("stalker_footsteps"):
		return

	_is_active = true
	_event_elapsed = 0.0
	_stalker_distance = start_distance
	_step_timer = 0.15
	_resume_grace_timer = 0.0
	_was_looking_back = false
	_was_player_moving = true
	_trailing_step_timer = -1.0
	var forward: Vector3 = _horizontal_forward(target_player)
	_update_stalker_position(target_player, forward)


func stop_event() -> void:
	_is_active = false
	HorrorEventLock.release("stalker_footsteps")
	_trailing_step_timer = -1.0
	_cooldown_timer = _rng.randf_range(min_cooldown, max_cooldown)


func is_event_active() -> bool:
	return _is_active


func _horizontal_forward(player: Node3D) -> Vector3:
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return Vector3.FORWARD
	return fwd.normalized()


func _update_stalker_position(player: Node3D, forward: Vector3) -> void:
	var right: Vector3 = Vector3.UP.cross(forward).normalized()
	_stalker_world_pos = (
		player.global_position
		- forward * _stalker_distance
		+ right * (_foot_side * 0.18)
		+ Vector3(0.0, 0.2, 0.0)
	)
	if _audio_step:
		_audio_step.global_position = _stalker_world_pos


func _play_step(is_running: bool, is_final: bool) -> void:
	if _audio_step == null or _audio_step.stream == null:
		return
	var min_p: float = 0.88 if is_running else 0.81
	var max_p: float = 0.99 if is_running else 0.92
	var next_pitch: float = _rng.randf_range(min_p, max_p)
	for _i: int in 4:
		if absf(next_pitch - _last_pitch) >= 0.03:
			break
		next_pitch = _rng.randf_range(min_p, max_p)
	_last_pitch = next_pitch
	_foot_side = -_foot_side

	var proximity: float = clampf(1.0 - (_stalker_distance / start_distance), 0.0, 1.0)
	var base_db: float = lerpf(-10.0, -2.5, proximity)
	if is_running:
		base_db += 2.5
	if is_final:
		base_db += 1.5

	_audio_step.pitch_scale = next_pitch
	_audio_step.volume_db = base_db + _rng.randf_range(-1.0, 1.0)
	_audio_step.play()
