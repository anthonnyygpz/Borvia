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
@onready var prompt_label: Label = $HUD/PromptLabel
@onready var held_box_label: Label = get_node_or_null("HUD/HeldBoxLabel")
@onready var held_box_node: Node3D = get_node_or_null("Camera3D/HeldBox")
@onready var held_box_label_top: Label3D = get_node_or_null("Camera3D/HeldBox/BoxMesh/LabelTop")
@onready var held_box_label_back: Label3D = get_node_or_null("Camera3D/HeldBox/BoxMesh/LabelBack")
@onready var audio_interact: AudioStreamPlayer3D = get_node_or_null("AudioPlayerInteract")
@onready var audio_box: AudioStreamPlayer3D = get_node_or_null("AudioPlayerBox")
@onready var audio_flashlight: AudioStreamPlayer3D = get_node_or_null("AudioPlayerFlashlight")

var current_interactable: Interactable = null
var held_box_product: String = ""
var held_box_units: int = 0
var held_box_capacity: int = 24
var _held_box_default_pos: Vector3 = Vector3(0.26, -0.3, -0.52)

var color_normal: Color = Color.WHITE
var color_interact: Color = Color.RED


func play_interact_sound(pitch: float = 1.0) -> void:
	if audio_interact:
		audio_interact.pitch_scale = pitch
		audio_interact.play()


func play_held_box_feedback() -> void:
	if not held_box_node or not held_box_node.visible:
		return
	var dip_pos: Vector3 = _held_box_default_pos + Vector3(0.0, -0.04, 0.03)
	var tween: Tween = create_tween()
	tween.tween_property(held_box_node, "position", dip_pos, 0.07)
	tween.tween_property(held_box_node, "position", _held_box_default_pos, 0.1)


func set_held_box(p_name: String, units: int = 24, capacity: int = 24) -> void:
	var was_holding: bool = not held_box_product.is_empty()
	held_box_product = p_name
	held_box_units = units
	held_box_capacity = capacity
	_update_held_box_ui()
	if not held_box_product.is_empty():
		if audio_box:
			audio_box.pitch_scale = 1.05
			audio_box.play()
		play_held_box_feedback()
	elif was_holding:
		if audio_box:
			audio_box.pitch_scale = 0.92
			audio_box.play()


func use_held_box_units(amount: int) -> int:
	if held_box_product.is_empty() or held_box_units <= 0:
		return 0
	var used: int = mini(amount, held_box_units)
	held_box_units -= used
	_update_held_box_ui()
	play_interact_sound(1.2)
	play_held_box_feedback()
	return used


func _update_held_box_ui() -> void:
	if held_box_label:
		if held_box_product.is_empty():
			held_box_label.visible = false
		elif held_box_units > 0:
			held_box_label.text = "Cargando: Caja de " + held_box_product + " (" + str(held_box_units) + "/" + str(held_box_capacity) + ")  [G: Soltar]"
			held_box_label.visible = true
		else:
			held_box_label.text = "Cargando: Caja de " + held_box_product + " (VACÍA 0/" + str(held_box_capacity) + ")  [G: Soltar]"
			held_box_label.visible = true

	if held_box_node:
		if held_box_product.is_empty():
			held_box_node.visible = false
		else:
			held_box_node.visible = true
			if held_box_label_top:
				held_box_label_top.text = held_box_product + "\n(" + str(held_box_units) + "/" + str(held_box_capacity) + ")"
			if held_box_label_back:
				held_box_label_back.text = held_box_product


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

			current_interactable.set_looking(true, self)
			crosshair.color = color_interact
			if prompt_label:
				var msg: String = current_interactable.prompt_message
				if msg.begins_with("Agotado") or msg.ends_with("(Lleno)") or msg.begins_with("Caja vacía"):
					prompt_label.text = msg
				else:
					prompt_label.text = "[E] " + msg if not msg.is_empty() else "[E]"
				prompt_label.visible = true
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
	if prompt_label:
		prompt_label.visible = false


func _ready() -> void:
	GameSettings.ensure_initialized()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		if audio_flashlight:
			audio_flashlight.pitch_scale = 1.05 if flashlight.visible else 0.92
			audio_flashlight.play()

	if event.is_action_pressed("interact") and current_interactable:
		current_interactable.interact(self)

	if event.is_action_pressed("drop_box") or (event is InputEventKey and event.pressed and event.keycode == KEY_G):
		if not held_box_product.is_empty():
			set_held_box("", 0, 0)

	if event is not InputEventMouseMotion or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return

	var relative := (event as InputEventMouseMotion).relative
	var sens: float = GameSettings.mouse_sensitivity
	var y_dir: float = -1.0 if GameSettings.invert_y else 1.0
	rotate_y(-relative.x * sens)
	camera.rotation.x = clampf(
		camera.rotation.x - relative.y * sens * y_dir,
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
