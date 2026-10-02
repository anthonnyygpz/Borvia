extends CharacterBody3D

const SPEED = 5.0
const RUN_SPEED = 7.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.002
const MAX_PITCH_DEGREES = 80.0

@onready var camera: Camera3D = $Camera3D
@onready var audio_steps: AudioStreamPlayer3D = $AudioPlayerSteps


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return

	if event is not InputEventMouseMotion or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return

	var relative := (event as InputEventMouseMotion).relative
	rotate_y(-relative.x * MOUSE_SENSITIVITY)
	camera.rotation.x = clampf(
		camera.rotation.x - relative.y * MOUSE_SENSITIVITY,
		deg_to_rad(-MAX_PITCH_DEGREES),
		deg_to_rad(MAX_PITCH_DEGREES),
	)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed := RUN_SPEED if Input.is_action_pressed("sprint") else SPEED
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
		# Reproducir pasos si estamos tocando el piso
		if is_on_floor():
			if not audio_steps.playing:
				audio_steps.play()
			# Acelerar el sonido de los pasos si estamos corriendo
			audio_steps.pitch_scale = 1.3 if speed == RUN_SPEED else 1.0
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
		audio_steps.stop()

	# Detener pasos si estamos saltando o cayendo
	if not is_on_floor():
		audio_steps.stop()

	move_and_slide()
