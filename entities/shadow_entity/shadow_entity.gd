class_name ShadowEntity
extends CharacterBody3D

signal sanity_drain_requested(amount: float, reason: String)
signal stalk_ended
signal behind_peek_vanished(was_seen: bool)
signal player_killed

enum State {
	HIDDEN,
	STALKING,
	BEHIND_PEEK,
	HUNTING,
	JUMPSCARE,
	MOUNTAIN_WATCH,
}

@export var stalk_speed: float = 0.0
@export var hunt_speed: float = 8.4
@export var catch_distance: float = 1.65
@export var vanish_distance: float = 2.8
@export var mountain_watch_mode: bool = false
@export var mountain_eye_scale: float = 1.85
@export var mountain_eye_energy: float = 7.5

@onready var visual_root: Node3D = $VisualRoot
@onready var entity_model: Node3D = get_node_or_null("VisualRoot/EntityModel")
@onready var head_node: Node3D = $VisualRoot/Head
@onready var jaw_pivot: Node3D = get_node_or_null("VisualRoot/Head/JawPivot")
@onready var eye_left: MeshInstance3D = $VisualRoot/Head/EyeLeft
@onready var eye_right: MeshInstance3D = $VisualRoot/Head/EyeRight
@onready var aura_light: OmniLight3D = $VisualRoot/AuraLight
@onready var audio_drone: AudioStreamPlayer3D = $AudioDrone
@onready var audio_steps: AudioStreamPlayer3D = $AudioSteps
@onready var audio_scare: AudioStreamPlayer3D = $AudioScare

var current_state: State = State.HIDDEN
var target_player: CharacterBody3D = null
var _anim_player: AnimationPlayer = null
var _walk_anim_name: StringName = &""
var _state_timer: float = 0.0
var _bob_time: float = 0.0
var _stare_warning_sent: bool = false
var _seen_by_player: bool = false
var _vanish_delay_timer: float = 0.0
var _behind_distance: float = 1.95
var _twitch_timer: float = 0.4
var _twitch_roll: float = 0.0


func _ready() -> void:
	add_to_group("exclude_blackout")
	if aura_light:
		aura_light.add_to_group("exclude_blackout")
	_setup_model_animation()
	if mountain_watch_mode:
		_enter_mountain_watch()
		return
	add_to_group("shadow_entity")
	hide_entity()


func _setup_model_animation() -> void:
	if entity_model == null:
		return
	_anim_player = _find_animation_player(entity_model)
	if _anim_player == null:
		return
	for anim_name: StringName in _anim_player.get_animation_list():
		if anim_name != &"RESET":
			_walk_anim_name = anim_name
			var anim: Animation = _anim_player.get_animation(anim_name)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR
			break


func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child: Node in root.get_children():
		var found: AnimationPlayer = _find_animation_player(child)
		if found != null:
			return found
	return null


func _set_model_anim_speed(speed: float) -> void:
	if _anim_player == null or _walk_anim_name == &"":
		return
	if speed <= 0.0:
		_anim_player.stop()
		return
	_anim_player.speed_scale = speed
	if not _anim_player.is_playing() or _anim_player.current_animation != _walk_anim_name:
		_anim_player.play(_walk_anim_name)


func _enter_mountain_watch() -> void:
	current_state = State.MOUNTAIN_WATCH
	visible = true
	_snap_to_terrain_height()
	_set_eyes_intensity(mountain_eye_energy)
	for eye: MeshInstance3D in [eye_left, eye_right]:
		if eye:
			eye.scale = Vector3.ONE * mountain_eye_scale
	if aura_light:
		aura_light.light_energy = 0.55
		aura_light.omni_range = 3.8
	if audio_drone:
		audio_drone.stop()
	if audio_steps:
		audio_steps.stop()
	_set_model_anim_speed(0.22)


func _snap_to_terrain_height() -> void:
	var terrain: Node = get_tree().current_scene.get_node_or_null("Terrain3D") if get_tree().current_scene else null
	if terrain and terrain.get("data"):
		var data: Variant = terrain.get("data")
		if data and data.has_method("get_height"):
			var h: float = float(data.call("get_height", global_position))
			if is_finite(h) and not is_nan(h):
				global_position.y = h - 0.15


func hide_entity() -> void:
	current_state = State.HIDDEN
	visible = false
	_state_timer = 0.0
	_stare_warning_sent = false
	_seen_by_player = false
	_vanish_delay_timer = 0.0
	if audio_drone:
		audio_drone.stop()
	if audio_steps:
		audio_steps.stop()
	_set_model_anim_speed(0.0)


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
	_set_eyes_intensity(3.4)
	if aura_light:
		aura_light.light_energy = 0.35
	if audio_drone:
		audio_drone.pitch_scale = 1.0
		audio_drone.play()
	_set_model_anim_speed(0.25)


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
	_set_eyes_intensity(1.8)
	if aura_light:
		aura_light.light_energy = 0.25
	if audio_drone:
		audio_drone.pitch_scale = 0.95
		audio_drone.play()
	_set_model_anim_speed(0.22)


func start_hunt(spawn_pos: Vector3, player: CharacterBody3D) -> void:
	if current_state == State.JUMPSCARE:
		return
	target_player = player
	global_position = spawn_pos
	current_state = State.HUNTING
	_state_timer = 6.5
	visible = true
	_face_player(1.0)
	_set_eyes_intensity(5.0)
	if aura_light:
		aura_light.light_energy = 1.2
	if audio_drone:
		audio_drone.pitch_scale = 0.85
		audio_drone.play()
	if audio_steps:
		audio_steps.pitch_scale = 1.35
		audio_steps.play()
	_set_model_anim_speed(2.1)


func trigger_jumpscare(player: CharacterBody3D) -> void:
	if current_state == State.JUMPSCARE:
		return
	target_player = player
	current_state = State.JUMPSCARE
	_state_timer = 1.4
	visible = true
	_set_eyes_intensity(8.0)
	if aura_light:
		aura_light.light_energy = 2.6

	if audio_steps:
		audio_steps.stop()
	if audio_drone:
		audio_drone.pitch_scale = 0.9
		audio_drone.play()
	if audio_scare:
		audio_scare.pitch_scale = 1.0
		audio_scare.play()
	_set_model_anim_speed(3.0)

	if target_player:
		target_player.set_physics_process(false)
		var cam: Camera3D = target_player.get_node_or_null("Camera3D") as Camera3D
		var forward: Vector3 = -target_player.global_transform.basis.z.normalized()
		if forward.length_squared() < 0.01:
			forward = Vector3(0, 0, -1)
		global_position = target_player.global_position + forward * 0.95
		_face_player(1.0)
		if cam:
			cam.look_at(head_node.global_position, Vector3.UP)


func _physics_process(delta: float) -> void:
	if current_state == State.HIDDEN:
		return

	_bob_time += delta
	if visual_root:
		visual_root.position.y = sin(_bob_time * 4.5) * 0.04
	_update_monster_pose(delta)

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
	if visual_root:
		var breath: float = sin(_bob_time * 1.65)
		visual_root.position.y = breath * 0.12
		visual_root.scale = Vector3(1.0 + breath * 0.055, 1.0 + breath * 0.045, 1.0 + breath * 0.065)
	if aura_light:
		aura_light.light_energy = 0.5 + sin(_bob_time * 1.65) * 0.2
	_set_eyes_intensity(mountain_eye_energy + sin(_bob_time * 1.65) * 0.9)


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
		_set_eyes_intensity(7.0)
		if aura_light:
			aura_light.light_energy = 1.1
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
	if target_player:
		var cam: Camera3D = target_player.get_node_or_null("Camera3D") as Camera3D
		if cam and head_node:
			var jitter: Vector3 = Vector3(
				randf_range(-0.09, 0.09),
				randf_range(-0.09, 0.09),
				randf_range(-0.09, 0.09)
			)
			cam.look_at(head_node.global_position + jitter, Vector3.UP)

	if _state_timer <= 0.0:
		hide_entity()
		player_killed.emit()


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


func _set_eyes_intensity(energy: float) -> void:
	for eye: MeshInstance3D in [eye_left, eye_right]:
		if eye and eye.material_override is StandardMaterial3D:
			var mat: StandardMaterial3D = eye.material_override as StandardMaterial3D
			mat.emission_energy_multiplier = energy


func _update_monster_pose(delta: float) -> void:
	if jaw_pivot == null:
		return
	var target_jaw_deg: float = -24.0 + sin(_bob_time * 6.5) * 6.0
	if current_state == State.HUNTING:
		target_jaw_deg = -40.0 + sin(_bob_time * 18.0) * 7.0
	elif current_state == State.JUMPSCARE:
		target_jaw_deg = -56.0 + sin(_bob_time * 32.0) * 6.0
	var target_rad: float = deg_to_rad(target_jaw_deg)
	jaw_pivot.rotation.x = lerpf(jaw_pivot.rotation.x, target_rad, clampf(delta * 16.0, 0.0, 1.0))

	_twitch_timer -= delta
	if _twitch_timer <= 0.0:
		_twitch_timer = randf_range(0.18, 1.1)
		_twitch_roll = randf_range(-0.34, 0.34) if randf() < 0.65 else 0.0
	if head_node:
		head_node.rotation.z = lerpf(head_node.rotation.z, _twitch_roll, clampf(delta * 18.0, 0.0, 1.0))
