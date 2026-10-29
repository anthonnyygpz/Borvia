extends CharacterBody3D

const SPEED = 5.0
const RUN_SPEED = 7.0
const JUMP_VELOCITY = 4.5
const MOUSE_SENSITIVITY = 0.002
const MAX_PITCH_DEGREES = 80.0

@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight
@onready var audio_steps: AudioStreamPlayer3D = $AudioPlayerSteps
@onready var interact_ray: RayCast3D = $Camera3D/RayCast3D
@onready var crosshair: ColorRect = $HUD/Crosshair

var current_interactable: Interactable = null

var color_normal: Color = Color.WHITE
var color_interact: Color = Color.RED


func _process(_delta: float) -> void:
	_detect_interactable()


func _detect_interactable() -> void:
	var looking_at_interactable := false

	if interact_ray.is_colliding():
		var collider = interact_ray.get_collider()
		# El raycast detecta el nodo collider
		# Buscamos el Interactable en toda la jerarquía del padre
		var interactable := _find_interactable(collider)

		if interactable:
			looking_at_interactable = true
			if current_interactable != interactable:
				_clear_interactable()
				current_interactable = interactable

			current_interactable.set_looking(true)
			crosshair.color = color_interact
		else:
			_clear_interactable()
	else:
		_clear_interactable()

	# Actualizar estado de "mirando" en el interactuable actual
	if current_interactable and not looking_at_interactable:
		current_interactable.set_looking(false)


func _find_interactable(node: Node) -> Interactable:
	if node is InteractMaker and (node as InteractMaker).interactable:
		var maker_interactable: Interactable = (node as InteractMaker).interactable
		if maker_interactable.can_interact_with(node):
			return maker_interactable

	var on_collider := _find_interactable_down(node)
	if on_collider and on_collider.can_interact_with(node):
		return on_collider

	var scope := _instanced_root(node)
	if scope == node:
		return null
	return _find_matching_interactable(scope, node)


func _find_matching_interactable(scope: Node, collider: Node) -> Interactable:
	if scope is Interactable and (scope as Interactable).can_interact_with(collider):
		return scope as Interactable

	for child in scope.get_children():
		var found := _find_matching_interactable(child, collider)
		if found:
			return found

	return null


func _instanced_root(node: Node) -> Node:
	var current := node
	while current:
		if not current.scene_file_path.is_empty():
			return current
		current = current.get_parent()
	return node


func _find_interactable_down(node: Node) -> Interactable:
	if node is Interactable:
		return node
	for child in node.get_children():
		var found := _find_interactable_down(child)
		if found:
			return found
	return null


func _clear_interactable() -> void:
	if current_interactable:
		current_interactable.set_looking(false)
		current_interactable = null
	crosshair.color = color_normal


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible

	if event.is_action_pressed("interact") and current_interactable:
		current_interactable.interact(self)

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
		deg_to_rad(MAX_PITCH_DEGREES)
	)


func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle Jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get the input direction and handle the deceleration/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	var current_speed := SPEED
	if Input.is_action_pressed("run"):
		current_speed = RUN_SPEED

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	# Audio de pasos
	if direction and is_on_floor():
		if not audio_steps.playing:
			audio_steps.play()
	else:
		audio_steps.stop()

	# Detener pasos si estamos saltando o cayendo
	if not is_on_floor():
		audio_steps.stop()

	move_and_slide()
