class_name BathroomWaterEvent
extends Node3D

signal sanity_drained(current_sanity: float)

const NORMAL_WATER_DISTANCE: float = 10.0
const EVENT_WATER_DISTANCE: float = 24.0
const HALLWAY_MIN_LOCAL_X: float = 0.8
const HALLWAY_MAX_LOCAL_Z: float = -5.95
const HALLWAY_EXIT_LOCAL_Z: float = -5.8
const SANITY_DRAIN_PER_SEC: float = 7.5
const SANITY_GRACE_SECONDS: float = 1.2
const RULE_VIOLATION_PENALTY: float = 28.0
const WHISPER_START_DB: float = -22.0
const WHISPER_MAX_DB: float = 2.0
const WHISPER_RAMP_SECONDS: float = 5.0

@export var bathroom_sink: BathroomSink
@export var hallway_lights: Array[LightPanel] = []
@export var architecture_root: Node3D
@export var whisper_sound: AudioStream
@export var weird_knock_sound: AudioStream
@export var weird_step_sound: AudioStream
@export var rule_failure_sound: AudioStream
@export var min_cooldown: float = 55.0
@export var max_cooldown: float = 120.0
@export_range(0.0, 1.0, 0.05) var trap_chance: float = 0.45

var sanity: float = 100.0

var _rng := RandomNumberGenerator.new()
var _cooldown_timer: float = 70.0
var _is_active: bool = false
var _is_trap: bool = false
var _lights_cut: bool = false
var _player_entered_hallway: bool = false
var _trap_elapsed: float = 0.0
var _weird_sfx_timer: float = 0.0
var _cleanup_timer: float = -1.0

var _audio_whisper: AudioStreamPlayer = null
var _audio_weird: AudioStreamPlayer3D = null
var _audio_fail: AudioStreamPlayer = null
var _dread_overlay: ColorRect = null
var _dread_alpha: float = 0.0


func _ready() -> void:
	_rng.randomize()
	_cooldown_timer = _rng.randf_range(min_cooldown, max_cooldown)
	_setup_audio()
	_setup_dread_overlay()
	call_deferred("_bind_sink")


func _setup_audio() -> void:
	_audio_whisper = AudioStreamPlayer.new()
	_audio_whisper.name = "AudioHallwayWhisper"
	_audio_whisper.stream = whisper_sound
	_audio_whisper.volume_db = WHISPER_START_DB
	_audio_whisper.bus = &"SFX"
	_audio_whisper.finished.connect(_on_whisper_finished)
	add_child(_audio_whisper)

	_audio_weird = AudioStreamPlayer3D.new()
	_audio_weird.name = "AudioHallwayWeird"
	_audio_weird.volume_db = -2.0
	_audio_weird.max_distance = 15.0
	_audio_weird.bus = &"SFX"
	add_child(_audio_weird)

	_audio_fail = AudioStreamPlayer.new()
	_audio_fail.name = "AudioRuleFailure"
	_audio_fail.stream = rule_failure_sound
	_audio_fail.volume_db = -3.0
	_audio_fail.bus = &"SFX"
	add_child(_audio_fail)


func _setup_dread_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HallwayDreadLayer"
	canvas.layer = 40
	add_child(canvas)

	_dread_overlay = ColorRect.new()
	_dread_overlay.name = "DreadOverlay"
	_dread_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dread_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dread_overlay.color = Color(0.18, 0.02, 0.02, 0.0)
	canvas.add_child(_dread_overlay)


func _bind_sink() -> void:
	if bathroom_sink and not bathroom_sink.water_toggled.is_connected(_on_sink_toggled):
		bathroom_sink.water_toggled.connect(_on_sink_toggled)


func _exit_tree() -> void:
	HorrorEventLock.release("bathroom_water")


func start_event(force_trap: int = -1) -> void:
	if bathroom_sink == null:
		return
	if force_trap >= 0:
		HorrorEventLock.force_acquire("bathroom_water")
	elif not HorrorEventLock.try_acquire("bathroom_water"):
		return
	_is_active = true
	var effective_trap_chance: float = SanityPacing.get_escalated_chance(get_tree(), trap_chance, 0.80)
	_is_trap = (force_trap == 1) if force_trap >= 0 else (_rng.randf() < effective_trap_chance)
	_lights_cut = false
	_player_entered_hallway = false
	_trap_elapsed = 0.0
	_cleanup_timer = -1.0
	_weird_sfx_timer = _rng.randf_range(1.6, 3.2)

	if bathroom_sink.audio_water:
		bathroom_sink.audio_water.max_distance = EVENT_WATER_DISTANCE
	if not bathroom_sink.is_water_running:
		bathroom_sink.toggle_water()


func stop_event() -> void:
	_is_active = false
	HorrorEventLock.release("bathroom_water")
	_lights_cut = false
	_player_entered_hallway = false
	_trap_elapsed = 0.0
	_cleanup_timer = -1.0
	_stop_hallway_sounds()
	_set_hallway_lights_off(false)
	if bathroom_sink:
		if bathroom_sink.audio_water:
			bathroom_sink.audio_water.max_distance = NORMAL_WATER_DISTANCE
		if bathroom_sink.is_water_running:
			bathroom_sink.toggle_water()
	_cooldown_timer = _rng.randf_range(min_cooldown, max_cooldown)


func _process(delta: float) -> void:
	if _cleanup_timer > 0.0:
		_cleanup_timer -= delta
		if _cleanup_timer <= 0.0:
			stop_event()

	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		_update_dread_visual(delta, false)
		return

	if not _is_active:
		_update_dread_visual(delta, false)
		if HorrorEventLock.is_busy():
			return
		var open_sign: OpenSign = get_tree().get_first_node_in_group("open_sign") as OpenSign
		if open_sign == null or open_sign.is_open:
			_cooldown_timer -= delta * SanityPacing.get_cooldown_speed(get_tree())
			if _cooldown_timer <= 0.0:
				start_event()
		return

	var in_hallway: bool = _is_player_in_hallway(player)
	if in_hallway and not _player_entered_hallway:
		_player_entered_hallway = true
		if _is_trap and not _lights_cut:
			_trigger_lights_out_trap(player)

	var in_trap_zone: bool = _lights_cut and in_hallway
	var draining: bool = false
	if in_trap_zone:
		_trap_elapsed += delta
		if _audio_whisper:
			var ramp_t: float = clampf(_trap_elapsed / WHISPER_RAMP_SECONDS, 0.0, 1.0)
			_audio_whisper.volume_db = lerpf(WHISPER_START_DB, WHISPER_MAX_DB, ramp_t)
		if _trap_elapsed >= SANITY_GRACE_SECONDS:
			draining = true
			_apply_sanity_drain(SANITY_DRAIN_PER_SEC * delta)
		_weird_sfx_timer -= delta
		if _weird_sfx_timer <= 0.0:
			_play_weird_hallway_sound(player)
			_weird_sfx_timer = _rng.randf_range(2.2, 4.4)
	elif _lights_cut and _has_player_exited_hallway(player):
		_stop_hallway_sounds()
		if _cleanup_timer < 0.0:
			_cleanup_timer = 1.8

	_update_dread_visual(delta, draining)


func _trigger_lights_out_trap(_player: Node3D) -> void:
	_lights_cut = true
	_trap_elapsed = 0.0
	_set_hallway_lights_off(true)
	if _audio_whisper and _audio_whisper.stream:
		_audio_whisper.volume_db = WHISPER_START_DB
		_audio_whisper.pitch_scale = _rng.randf_range(0.92, 1.02)
		_audio_whisper.play()


func _on_sink_toggled(is_running: bool) -> void:
	if not _is_active or is_running:
		return
	if _lights_cut:
		_apply_sanity_drain(RULE_VIOLATION_PENALTY)
		if _audio_fail and _audio_fail.stream:
			_audio_fail.play()
		_dread_alpha = minf(_dread_alpha + 0.35, 0.65)
	else:
		stop_event()


func _apply_sanity_drain(amount: float) -> void:
	sanity = SanityPacing.change_sanity(
		get_tree(),
		-amount,
		"Regla #1: Sal del pasillo del baño cuando se apague la luz." if amount >= RULE_VIOLATION_PENALTY else "",
		false
	)
	sanity_drained.emit(sanity)


func _play_weird_hallway_sound(player: Node3D) -> void:
	if _audio_weird == null:
		return
	var stream: AudioStream = weird_knock_sound if _rng.randf() < 0.5 else weird_step_sound
	if stream == null:
		return
	var forward: Vector3 = _horizontal_forward(player)
	var side: Vector3 = Vector3.UP.cross(forward).normalized()
	var offset: Vector3 = -forward * _rng.randf_range(1.6, 3.4) + side * _rng.randf_range(-0.8, 0.8)
	_audio_weird.global_position = player.global_position + offset + Vector3(0.0, 1.1, 0.0)
	_audio_weird.stream = stream
	_audio_weird.pitch_scale = _rng.randf_range(0.76, 0.94)
	_audio_weird.play()


func _on_whisper_finished() -> void:
	if _is_active and _lights_cut and _audio_whisper:
		var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
		if player and _is_player_in_hallway(player):
			_audio_whisper.pitch_scale = _rng.randf_range(0.82, 0.96)
			_audio_whisper.play()


func _stop_hallway_sounds() -> void:
	if _audio_whisper and _audio_whisper.playing:
		_audio_whisper.stop()
	if _audio_weird and _audio_weird.playing:
		_audio_weird.stop()


func _set_hallway_lights_off(off: bool) -> void:
	for panel: LightPanel in hallway_lights:
		if is_instance_valid(panel):
			panel.set_forced_off(off)


func _update_dread_visual(delta: float, draining: bool) -> void:
	if _dread_overlay == null:
		return
	var target: float = (0.28 + sin(Time.get_ticks_msec() * 0.008) * 0.08) if draining else 0.0
	var rate: float = 3.5 if draining else 4.5
	_dread_alpha = lerpf(_dread_alpha, target, 1.0 - exp(-rate * delta))
	_dread_overlay.color.a = clampf(_dread_alpha, 0.0, 0.65)


func _player_local_pos(player: Node3D) -> Vector3:
	if architecture_root:
		return architecture_root.to_local(player.global_position)
	return player.global_position


func _is_player_in_hallway(player: Node3D) -> bool:
	var local: Vector3 = _player_local_pos(player)
	return local.x >= HALLWAY_MIN_LOCAL_X and local.z < HALLWAY_MAX_LOCAL_Z


func _has_player_exited_hallway(player: Node3D) -> bool:
	var local: Vector3 = _player_local_pos(player)
	return local.z >= HALLWAY_EXIT_LOCAL_Z or local.x < HALLWAY_MIN_LOCAL_X - 0.3


func _horizontal_forward(player: Node3D) -> Vector3:
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
