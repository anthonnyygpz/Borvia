class_name ShadowEntity
extends CharacterBody3D

signal sanity_drain_requested(amount: float, reason: String)
signal stalk_ended
signal behind_peek_vanished(was_seen: bool)
signal doorway_peek_finished(was_seen: bool)
signal player_killed

enum State {
	HIDDEN,
	STALKING,
	BEHIND_PEEK,
	DOORWAY_PEEK,
	HUNTING,
	JUMPSCARE,
	MOUNTAIN_WATCH,
}

const JUMPSCARE_DURATION: float = 2.35
const JUMPSCARE_START_DISTANCE: float = 2.25
const JUMPSCARE_GRAB_DISTANCE: float = 0.92
const JUMPSCARE_END_DISTANCE: float = 0.78

@export var stalk_speed: float = 0.0
@export var hunt_speed: float = 8.4
@export var catch_distance: float = 1.65
@export var vanish_distance: float = 2.8
@export var mountain_watch_mode: bool = false

@onready var visual_root: Node3D = $VisualRoot
@onready var entity_model: Node3D = get_node_or_null("VisualRoot/EntityModel")
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var audio_drone: AudioStreamPlayer3D = $AudioDrone
@onready var audio_steps: AudioStreamPlayer3D = $AudioSteps
@onready var audio_scare: AudioStreamPlayer3D = $AudioScare

var current_state: State = State.HIDDEN
var target_player: CharacterBody3D = null
var _skeleton: Skeleton3D = null
var _head_bone_idx: int = -1
var _state_machine: AnimationNodeStateMachinePlayback = null
var _state_timer: float = 0.0
var _stare_warning_sent: bool = false
var _seen_by_player: bool = false
var _vanish_delay_timer: float = 0.0
var _behind_distance: float = 1.95
var _peek_hidden_pos: Vector3 = Vector3.ZERO
var _peek_retracting: bool = false
var _peek_tween: Tween = null
var _saved_home_transform: Transform3D = Transform3D.IDENTITY
var _saved_home_visible: bool = false
var _saved_home_state: State = State.HIDDEN
var _has_saved_home: bool = false
var _jumpscare_elapsed: float = 0.0
var _jumpscare_origin: Vector3 = Vector3.ZERO
var _jumpscare_grab_pos: Vector3 = Vector3.ZERO
var _jumpscare_target: Vector3 = Vector3.ZERO
var _jumpscare_cam_base_fov: float = 75.0
var _jumpscare_cam_base_pos: Vector3 = Vector3.ZERO
var _jumpscare_cam_start_basis: Basis = Basis.IDENTITY
var _jumpscare_slash_triggered: bool = false
var _jumpscare_slam_triggered: bool = false
var _jumpscare_light: OmniLight3D = null


func _ready() -> void:
	add_to_group("exclude_blackout")
	_setup_animation_rig()
	if mountain_watch_mode:
		_enter_mountain_watch()
		return
	add_to_group("shadow_entity")
	hide_entity()


func _setup_animation_rig() -> void:
	if entity_model:
		_skeleton = _find_skeleton(entity_model)
		if _skeleton:
			_head_bone_idx = _skeleton.find_bone("Face")
			if _head_bone_idx == -1:
				_head_bone_idx = _skeleton.find_bone("Head")
	if animation_tree:
		animation_tree.active = true
		_state_machine = animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback


func _find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child: Node in root.get_children():
		var found: Skeleton3D = _find_skeleton(child)
		if found != null:
			return found
	return null


func play_idle() -> void:
	_set_anim_state(&"FeralIdle")


func play_walk() -> void:
	_set_anim_state(&"Walking")


func play_run() -> void:
	_set_anim_state(&"Hunting")


func play_strike() -> void:
	_set_anim_state(&"Striking")


func _set_anim_state(state_name: StringName) -> void:
	if animation_tree == null:
		return
	if state_name == &"":
		animation_tree.active = false
		return
	if not animation_tree.active:
		animation_tree.active = true
	if _state_machine == null:
		_state_machine = animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if _state_machine:
		_state_machine.travel(state_name)


func _enter_mountain_watch() -> void:
	current_state = State.MOUNTAIN_WATCH
	visible = true
	_snap_to_terrain_height()
	if audio_drone:
		audio_drone.stop()
	if audio_steps:
		audio_steps.stop()
	_set_anim_state(&"FeralIdle")


func _snap_to_terrain_height() -> void:
	var terrain: Node = get_tree().current_scene.get_node_or_null("Terrain3D") if get_tree().current_scene else null
	if terrain and terrain.get("data"):
		var data: Variant = terrain.get("data")
		if data and data.has_method("get_height"):
			var h: float = float(data.call("get_height", global_position))
			if is_finite(h) and not is_nan(h):
				global_position.y = h - 0.02


func hide_entity() -> void:
	_stop_peek_tween()
	_reset_visual_pose()
	current_state = State.HIDDEN
	visible = false
	_state_timer = 0.0
	_stare_warning_sent = false
	_seen_by_player = false
	_vanish_delay_timer = 0.0
	_peek_retracting = false
	if audio_drone:
		audio_drone.stop()
	if audio_steps:
		audio_steps.stop()
	if _jumpscare_light:
		_jumpscare_light.visible = false
	_set_anim_state(&"")


func is_doorway_peeking() -> bool:
	return current_state == State.DOORWAY_PEEK


func is_doorway_retracting() -> bool:
	return current_state == State.DOORWAY_PEEK and _peek_retracting


func start_doorway_peek(
	peek_world_pos: Vector3,
	hidden_world_pos: Vector3,
	look_target_world: Vector3,
	lean_degrees: float = 16.0,
	crouch_offset_y: float = -0.30,
) -> bool:
	if current_state == State.HUNTING or current_state == State.JUMPSCARE or current_state == State.DOORWAY_PEEK:
		return false
	_stop_peek_tween()
	_saved_home_transform = global_transform
	_saved_home_visible = visible
	_saved_home_state = current_state
	_has_saved_home = true
	_peek_hidden_pos = hidden_world_pos
	_peek_retracting = false
	current_state = State.DOORWAY_PEEK

	global_position = peek_world_pos
	var look_dir: Vector3 = look_target_world - peek_world_pos
	look_dir.y = 0.0
	if look_dir.length_squared() > 0.001:
		var saved_scale: Vector3 = scale
		transform.basis = Basis.looking_at(look_dir.normalized(), Vector3.UP).scaled(saved_scale)

	if visual_root:
		visual_root.position = Vector3(0.0, crouch_offset_y, 0.0)
		visual_root.rotation_degrees = Vector3(0.0, 0.0, lean_degrees)

	if audio_drone:
		audio_drone.stop()
	if audio_steps:
		audio_steps.stop()

	visible = true
	_set_anim_state(&"FeralIdle")
	return true


func retract_doorway_peek(was_seen: bool, freeze_delay: float = 0.09, retract_duration: float = 0.22) -> void:
	if current_state != State.DOORWAY_PEEK or _peek_retracting:
		return
	_peek_retracting = true
	_stop_peek_tween()

	_peek_tween = create_tween()
	if freeze_delay > 0.0:
		_peek_tween.tween_interval(freeze_delay)
	_peek_tween.tween_property(self, "global_position", _peek_hidden_pos, retract_duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	if visual_root:
		_peek_tween.parallel().tween_property(visual_root, "rotation_degrees:z", 0.0, retract_duration * 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_peek_tween.tween_callback(_hide_after_doorway_retract)
	_peek_tween.tween_interval(0.35)
	_peek_tween.tween_callback(_finish_doorway_peek.bind(was_seen))


func cancel_doorway_peek() -> void:
	if current_state != State.DOORWAY_PEEK:
		return
	_stop_peek_tween()
	_restore_saved_home()
	doorway_peek_finished.emit(false)


func _hide_after_doorway_retract() -> void:
	visible = false
	_reset_visual_pose()
	_set_anim_state(&"")


func _finish_doorway_peek(was_seen: bool) -> void:
	_peek_tween = null
	_restore_saved_home()
	doorway_peek_finished.emit(was_seen)


func _restore_saved_home() -> void:
	_reset_visual_pose()
	_peek_retracting = false
	if _has_saved_home:
		global_transform = _saved_home_transform
		var prev_state: State = _saved_home_state
		var prev_visible: bool = _saved_home_visible
		_has_saved_home = false
		if prev_state == State.MOUNTAIN_WATCH:
			current_state = State.MOUNTAIN_WATCH
			visible = prev_visible
			if visible:
				_set_anim_state(&"FeralIdle")
			else:
				_set_anim_state(&"")
		else:
			hide_entity()
	else:
		hide_entity()


func _stop_peek_tween() -> void:
	if _peek_tween and _peek_tween.is_valid():
		_peek_tween.kill()
	_peek_tween = null


func _reset_visual_pose() -> void:
	if visual_root:
		visual_root.position = Vector3.ZERO
		visual_root.rotation_degrees = Vector3.ZERO


func spawn_behind_player(player: CharacterBody3D, distance: float = 1.95, duration: float = 7.5) -> void:
	if not player or current_state == State.JUMPSCARE or current_state == State.HUNTING:
		return
	target_player = player
	_behind_distance = distance
	_state_timer = duration
	_seen_by_player = false
	_vanish_delay_timer = 0.0
	current_state = State.BEHIND_PEEK

	global_position = _compute_behind_player_position(player, distance)
	visible = true
	_face_player(1.0)
	if audio_drone:
		audio_drone.pitch_scale = 1.0
		audio_drone.play()
	_set_anim_state(&"FeralIdle")


func _compute_behind_player_position(player: CharacterBody3D, distance: float) -> Vector3:
	var back_dir: Vector3 = player.global_transform.basis.z
	back_dir.y = 0.0
	if back_dir.length_squared() < 0.001:
		back_dir = Vector3(0.0, 0.0, 1.0)
	else:
		back_dir = back_dir.normalized()

	var pos: Vector3 = player.global_position + back_dir * distance
	pos.x = clampf(pos.x, -15.1, 9.6)
	pos.z = clampf(pos.z, 0.75, 17.3)
	pos.y = 0.0
	return pos


func spawn_stalking(spawn_pos: Vector3, player: CharacterBody3D, duration: float = 11.0) -> void:
	target_player = player
	global_position = spawn_pos
	current_state = State.STALKING
	_state_timer = duration
	_stare_warning_sent = false
	visible = true
	_face_player(1.0)
	if audio_drone:
		audio_drone.pitch_scale = 0.95
		audio_drone.play()
	_set_anim_state(&"FeralIdle")


func start_hunt(spawn_pos: Vector3, player: CharacterBody3D) -> void:
	if current_state == State.JUMPSCARE:
		return
	target_player = player
	global_position = spawn_pos
	current_state = State.HUNTING
	_state_timer = 6.5
	visible = true
	_face_player(1.0)
	if audio_drone:
		audio_drone.pitch_scale = 0.85
		audio_drone.play()
	if audio_steps:
		audio_steps.pitch_scale = 1.35
		audio_steps.play()
	_set_anim_state(&"Hunting")


func _start_anim_state_immediate(state_name: StringName) -> void:
	if animation_tree == null:
		return
	if not animation_tree.active:
		animation_tree.active = true
	if _state_machine == null:
		_state_machine = animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if _state_machine:
		_state_machine.start(state_name, true)


func trigger_jumpscare(player: CharacterBody3D) -> void:
	if current_state == State.JUMPSCARE:
		return
	_stop_peek_tween()
	_reset_visual_pose()
	_peek_retracting = false
	target_player = player
	current_state = State.JUMPSCARE
	_state_timer = JUMPSCARE_DURATION
	_jumpscare_elapsed = 0.0
	_jumpscare_slash_triggered = false
	_jumpscare_slam_triggered = false
	visible = true

	if audio_steps:
		audio_steps.pitch_scale = 1.45
		audio_steps.play()
	if audio_drone:
		audio_drone.pitch_scale = 0.78
		audio_drone.play()
	_ensure_jumpscare_light()
	if _jumpscare_light:
		_jumpscare_light.light_energy = 1.4
		_jumpscare_light.visible = true
	_start_anim_state_immediate(&"KillExecution")

	if target_player:
		if target_player.has_method("enter_death_cinematic"):
			target_player.call("enter_death_cinematic")
		else:
			target_player.set_physics_process(false)
			target_player.set_process_input(false)
			target_player.set_process_unhandled_input(false)
		get_tree().call_group("phone_dialogue", "force_close", false, true)
		var hud: HorrorHUD = get_tree().get_first_node_in_group("horror_hud") as HorrorHUD
		if hud:
			hud.prepare_for_kill_animation()
		var cam: Camera3D = target_player.get_node_or_null("Camera3D") as Camera3D
		var spawn_dir: Vector3 = _pick_clear_jumpscare_direction(target_player)
		var clear_dist: float = _measure_clear_distance(target_player, spawn_dir, JUMPSCARE_START_DISTANCE)
		var start_dist: float = clampf(clear_dist, 1.20, JUMPSCARE_START_DISTANCE)
		var grab_dist: float = minf(JUMPSCARE_GRAB_DISTANCE, start_dist - 0.18)
		var end_dist: float = minf(JUMPSCARE_END_DISTANCE, grab_dist - 0.10)

		_jumpscare_origin = target_player.global_position + spawn_dir * start_dist
		_jumpscare_grab_pos = target_player.global_position + spawn_dir * grab_dist
		_jumpscare_target = target_player.global_position + spawn_dir * end_dist
		global_position = _jumpscare_origin
		_face_player(1.0)
		if cam:
			_jumpscare_cam_base_fov = cam.fov
			_jumpscare_cam_base_pos = cam.position
			_jumpscare_cam_start_basis = cam.global_transform.basis.orthonormalized()


func _physics_process(delta: float) -> void:
	if current_state == State.HIDDEN:
		return

	match current_state:
		State.STALKING:
			_process_stalking(delta)
		State.BEHIND_PEEK:
			_process_behind_peek(delta)
		State.HUNTING:
			_process_hunting(delta)
		State.JUMPSCARE:
			_process_jumpscare(delta)
		State.MOUNTAIN_WATCH:
			_process_mountain_watch(delta)


func _process_mountain_watch(delta: float) -> void:
	if target_player == null:
		target_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if target_player:
		_face_player(delta * 2.5)


func _process_behind_peek(delta: float) -> void:
	if not target_player:
		hide_entity()
		behind_peek_vanished.emit(false)
		return

	_face_player(delta * 14.0)

	if _seen_by_player:
		_vanish_delay_timer -= delta
		if _vanish_delay_timer <= 0.0:
			hide_entity()
			behind_peek_vanished.emit(true)
		return

	_state_timer -= delta
	if _state_timer <= 0.0:
		hide_entity()
		behind_peek_vanished.emit(false)
		return

	if _is_player_looking_at_me(0.58):
		_seen_by_player = true
		_vanish_delay_timer = 0.16
		if audio_scare:
			audio_scare.pitch_scale = 0.65
			audio_scare.play()
		return

	var desired_pos: Vector3 = _compute_behind_player_position(target_player, _behind_distance)
	global_position = global_position.lerp(desired_pos, clampf(delta * 5.5, 0.0, 1.0))


func _process_stalking(delta: float) -> void:
	_state_timer -= delta
	if not target_player or _state_timer <= 0.0:
		hide_entity()
		stalk_ended.emit()
		return

	_face_player(delta * 6.0)

	var dist: float = global_position.distance_to(target_player.global_position)
	if dist <= vanish_distance:
		if audio_scare:
			audio_scare.pitch_scale = 0.55
			audio_scare.play()
		hide_entity()
		stalk_ended.emit()
		return

	if _is_player_looking_at_me():
		var flashlight_on: bool = _is_player_flashlight_on()
		if flashlight_on:
			var reason: String = "Regla #5: ¡Apaga la linterna y no mires al Ente Oscuro!" if not _stare_warning_sent else ""
			_stare_warning_sent = true
			sanity_drain_requested.emit(11.0 * delta, reason)
		else:
			sanity_drain_requested.emit(4.0 * delta, "")


func _process_hunting(delta: float) -> void:
	_state_timer -= delta
	if not target_player:
		hide_entity()
		return

	_face_player(delta * 12.0)
	var to_player: Vector3 = target_player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	if dist <= catch_distance or _state_timer <= 0.0:
		trigger_jumpscare(target_player)
		return

	var dir: Vector3 = to_player.normalized()
	global_position += dir * hunt_speed * delta


func _process_jumpscare(delta: float) -> void:
	_state_timer -= delta
	_jumpscare_elapsed += delta
	var e: float = _jumpscare_elapsed

	# Phase 1 (0.00..0.45): sprint rush in; Phase 2 (0.45..1.42): hold & lift; Phase 3 (1.42..1.68): lethal slash lunge
	if e < 0.45:
		var rush_t: float = clampf(e / 0.45, 0.0, 1.0)
		global_position = _jumpscare_origin.lerp(_jumpscare_grab_pos, rush_t * rush_t)
	elif e < 1.42:
		if audio_steps and audio_steps.playing:
			audio_steps.stop()
		global_position = _jumpscare_grab_pos
	else:
		var slash_t: float = clampf((e - 1.42) / 0.26, 0.0, 1.0)
		global_position = _jumpscare_grab_pos.lerp(_jumpscare_target, slash_t)
	_face_player(1.0)

	# Trigger scream + crimson slash flash at overhead wind-up -> slash
	if not _jumpscare_slash_triggered and e >= 1.44:
		_jumpscare_slash_triggered = true
		if audio_scare:
			audio_scare.pitch_scale = 0.94
			audio_scare.play()
		var hud: HorrorHUD = get_tree().get_first_node_in_group("horror_hud") as HorrorHUD
		if hud:
			hud.trigger_kill_impact_flash()

	# Floor slam thud when player hits the tiles
	if not _jumpscare_slam_triggered and e >= 1.92:
		_jumpscare_slam_triggered = true
		if audio_steps:
			audio_steps.pitch_scale = 0.62
			audio_steps.play()

	if target_player:
		var cam: Camera3D = target_player.get_node_or_null("Camera3D") as Camera3D
		if cam:
			var cam_offset := Vector3.ZERO
			var roll_deg: float = 0.0
			var shake_amp: float = 0.02
			var target_fov: float = _jumpscare_cam_base_fov

			if e < 0.45:
				# Forced whip-turn & crouch brace
				var p1: float = e / 0.45
				shake_amp = lerpf(0.015, 0.045, p1)
				target_fov = lerpf(_jumpscare_cam_base_fov, _jumpscare_cam_base_fov - 8.0, p1)
				roll_deg = sin(e * 28.0) * 2.5
			elif e < 1.42:
				# Two-handed grab & hoisted +0.50m off the ground right in front of ShadowEntity's face
				var lift_t: float = clampf((e - 0.45) / 0.42, 0.0, 1.0)
				var smooth_lift: float = lift_t * lift_t * (3.0 - 2.0 * lift_t)
				var struggle_x: float = sin(e * 22.0) * 0.025
				var struggle_y: float = cos(e * 17.0) * 0.018
				cam_offset = Vector3(struggle_x, 0.50 * smooth_lift + struggle_y, 0.0)
				shake_amp = 0.04 + 0.025 * sin(e * 19.0)
				target_fov = lerpf(_jumpscare_cam_base_fov - 8.0, maxf(_jumpscare_cam_base_fov - 21.0, 48.0), smooth_lift)
				roll_deg = lerpf(0.0, -9.0, smooth_lift) + sin(e * 24.0) * 3.0
			elif e < 1.70:
				# Overhead wind-up -> violent claw slash across camera
				var slash_p: float = (e - 1.42) / 0.28
				cam_offset = Vector3(lerpf(0.0, 0.14, slash_p), lerpf(0.50, 0.36, slash_p), 0.0)
				shake_amp = lerpf(0.06, 0.16, slash_p)
				target_fov = lerpf(maxf(_jumpscare_cam_base_fov - 21.0, 48.0), _jumpscare_cam_base_fov - 6.0, slash_p)
				roll_deg = lerpf(-9.0, 34.0, slash_p * slash_p)
			else:
				# Brutal slam down onto the store floor with bounce, staring up at the looming entity
				var fall_p: float = clampf((e - 1.70) / 0.30, 0.0, 1.0)
				var bounce: float = sin(clampf((e - 1.98) / 0.22, 0.0, 1.0) * PI) * 0.09 if e >= 1.98 else 0.0
				var drop_y: float = lerpf(0.36, -1.24, fall_p * fall_p) + bounce
				cam_offset = Vector3(0.14, drop_y, 0.0)
				shake_amp = lerpf(0.12, 0.015, clampf((e - 1.70) / 0.55, 0.0, 1.0))
				target_fov = _jumpscare_cam_base_fov + 4.0
				roll_deg = lerpf(34.0, 56.0, fall_p)

			cam.position = _jumpscare_cam_base_pos + cam_offset
			cam.fov = target_fov

			var jitter: Vector3 = Vector3(
				randf_range(-shake_amp, shake_amp),
				randf_range(-shake_amp, shake_amp),
				randf_range(-shake_amp, shake_amp)
			)
			var look_target: Vector3 = _get_head_world_position() + jitter
			var to_head: Vector3 = look_target - cam.global_position
			if to_head.length_squared() > 0.001:
				var desired_basis: Basis = Basis.looking_at(to_head.normalized(), Vector3.UP)
				if e < 0.30:
					var turn_t: float = clampf(e / 0.30, 0.0, 1.0)
					var smooth_turn: float = turn_t * turn_t * (3.0 - 2.0 * turn_t)
					cam.global_transform.basis = _jumpscare_cam_start_basis.slerp(desired_basis, smooth_turn)
				else:
					cam.global_transform.basis = desired_basis
				cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(roll_deg))

	if _jumpscare_light:
		var pulse_light: float = 3.2 if (e >= 1.44 and e <= 1.78) else 1.85
		_jumpscare_light.light_energy = pulse_light + randf_range(-0.3, 0.3)

	if _state_timer <= 0.0:
		hide_entity()
		player_killed.emit()


func _ensure_jumpscare_light() -> void:
	if _jumpscare_light != null:
		return
	_jumpscare_light = OmniLight3D.new()
	_jumpscare_light.name = "JumpscareFaceLight"
	_jumpscare_light.position = Vector3(0.0, 1.65, -0.55)
	_jumpscare_light.light_color = Color(1.0, 0.32, 0.26, 1.0)
	_jumpscare_light.light_energy = 1.8
	_jumpscare_light.omni_range = 3.2
	_jumpscare_light.shadow_enabled = false
	_jumpscare_light.visible = false
	add_child(_jumpscare_light)


func _pick_clear_jumpscare_direction(player: CharacterBody3D) -> Vector3:
	var forward: Vector3 = -player.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var candidates: Array[Vector3] = [forward, -forward, right, -right]
	var best_dir: Vector3 = forward
	var best_dist: float = -1.0
	for dir: Vector3 in candidates:
		var d: float = _measure_clear_distance(player, dir, JUMPSCARE_START_DISTANCE)
		if d >= JUMPSCARE_START_DISTANCE - 0.05:
			return dir
		if d > best_dist:
			best_dist = d
			best_dir = dir
	return best_dir


func _measure_clear_distance(player: CharacterBody3D, dir: Vector3, max_dist: float) -> float:
	var world: World3D = get_world_3d()
	if world == null:
		return max_dist
	var origin: Vector3 = player.global_position + Vector3(0.0, 1.25, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist)
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return max_dist
	var hit_pos: Vector3 = hit.get("position", origin + dir * max_dist)
	return maxf(0.85, origin.distance_to(hit_pos) - 0.32)


func _face_player(weight: float) -> void:
	if not target_player:
		return
	var diff: Vector3 = target_player.global_position - global_position
	diff.y = 0.0
	if diff.length_squared() < 0.001:
		return
	var saved_scale: Vector3 = scale
	var target_basis: Basis = Basis.looking_at(diff.normalized(), Vector3.UP)
	var current_rot: Basis = transform.basis.orthonormalized()
	transform.basis = current_rot.slerp(target_basis, clampf(weight, 0.0, 1.0)).scaled(saved_scale)


func _is_player_looking_at_me(dot_threshold: float = 0.72) -> bool:
	if not target_player:
		return false
	var cam: Node3D = target_player.get_node_or_null("Camera3D") as Node3D
	var basis_node: Node3D = cam if cam else (target_player as Node3D)
	var to_entity: Vector3 = global_position - basis_node.global_position
	to_entity.y = 0.0
	var dist: float = to_entity.length()
	if dist < 0.05 or dist > 16.0:
		return false
	var forward: Vector3 = -basis_node.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		return false
	var dot: float = forward.normalized().dot(to_entity.normalized())
	return dot > dot_threshold


func _is_player_flashlight_on() -> bool:
	if not target_player:
		return false
	var flash: SpotLight3D = target_player.get_node_or_null("Camera3D/Flashlight") as SpotLight3D
	return flash != null and flash.visible


func get_head_world_position() -> Vector3:
	return _get_head_world_position()


func _get_head_world_position() -> Vector3:
	if _skeleton and _head_bone_idx != -1:
		return (_skeleton.global_transform * _skeleton.get_bone_global_pose(_head_bone_idx)).origin
	return global_position + Vector3(0.0, 1.65, 0.0)
