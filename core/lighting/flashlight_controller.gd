class_name FlashlightController
extends SpotLight3D

const COOKIE_SIZE: int = 256
const SWAY_FOLLOW_SPEED: float = 14.0
const BREATHE_SPEED: float = 1.8
const BREATHE_AMOUNT: float = 0.004
const WALK_BOB_SPEED: float = 9.5
const WALK_BOB_AMOUNT: float = 0.012
const TURN_ON_DURATION: float = 0.08

@export var base_energy: float = 5.5
@export var spill_base_energy: float = 0.75

@onready var _spill_light: SpotLight3D = get_node_or_null("FlashlightSpill")

var _rest_position: Vector3 = Vector3.ZERO
var _aim_basis: Basis = Basis.IDENTITY
var _sway_time: float = 0.0
var _power_tween: Tween = null
var _was_visible: bool = false


func _ready() -> void:
	_rest_position = position
	light_projector = _build_optical_cookie()
	light_energy = base_energy
	if _spill_light:
		_spill_light.light_energy = spill_base_energy
	var parent_node: Node3D = get_parent() as Node3D
	if parent_node:
		_aim_basis = parent_node.global_basis
	_was_visible = visible


func _process(delta: float) -> void:
	if visible != _was_visible:
		_was_visible = visible
		if visible:
			_play_turn_on_ramp()

	if not visible:
		var parent_node: Node3D = get_parent() as Node3D
		if parent_node:
			_aim_basis = parent_node.global_basis
		return

	_update_hand_motion(delta)


func _update_hand_motion(delta: float) -> void:
	var parent_cam: Node3D = get_parent() as Node3D
	if parent_cam == null:
		return

	var target_basis: Basis = parent_cam.global_basis
	var weight: float = 1.0 - exp(-SWAY_FOLLOW_SPEED * delta)
	_aim_basis = _aim_basis.slerp(target_basis, weight)
	global_basis = _aim_basis

	var speed_ratio: float = _get_owner_horizontal_speed_ratio()
	_sway_time += delta * (WALK_BOB_SPEED if speed_ratio > 0.05 else BREATHE_SPEED)
	var bob_amp: float = lerpf(BREATHE_AMOUNT, WALK_BOB_AMOUNT, speed_ratio)
	var bob_x: float = cos(_sway_time * 0.5) * bob_amp * 0.7
	var bob_y: float = sin(_sway_time) * bob_amp
	position = _rest_position + Vector3(bob_x, bob_y, 0.0)


func _get_owner_horizontal_speed_ratio() -> float:
	var body: CharacterBody3D = owner as CharacterBody3D
	if body == null or not body.is_on_floor():
		return 0.0
	var horiz_speed: float = Vector2(body.velocity.x, body.velocity.z).length()
	return clampf(horiz_speed / 3.2, 0.0, 1.0)


func _play_turn_on_ramp() -> void:
	if _power_tween and _power_tween.is_valid():
		_power_tween.kill()
	light_energy = 0.15 * base_energy
	if _spill_light:
		_spill_light.light_energy = 0.15 * spill_base_energy
	_power_tween = create_tween().set_parallel(true)
	_power_tween.tween_property(self, "light_energy", base_energy, TURN_ON_DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if _spill_light:
		_power_tween.tween_property(_spill_light, "light_energy", spill_base_energy, TURN_ON_DURATION).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _build_optical_cookie() -> ImageTexture:
	var img: Image = Image.create(COOKIE_SIZE, COOKIE_SIZE, false, Image.FORMAT_RGB8)
	var half: float = float(COOKIE_SIZE) * 0.5
	for y: int in COOKIE_SIZE:
		var ny: float = (float(y) + 0.5 - half) / half
		for x: int in COOKIE_SIZE:
			var nx: float = (float(x) + 0.5 - half) / half
			var r: float = sqrt(nx * nx + ny * ny)
			if r >= 1.0:
				img.set_pixel(x, y, Color.BLACK)
				continue

			var hotspot: float = exp(-pow(r / 0.34, 2.2)) * 0.82
			var corona: float = exp(-pow(r / 0.68, 2.6)) * 0.38
			var lens_ring: float = exp(-pow((r - 0.74) / 0.09, 2.0)) * 0.14
			var edge_fade: float = smoothstep(1.0, 0.78, r)
			var intensity: float = clampf((hotspot + corona + lens_ring) * edge_fade, 0.0, 1.0)

			var warmth: float = clampf(1.0 - r * 0.12, 0.88, 1.0)
			var color := Color(intensity, intensity * (0.97 * warmth + 0.03), intensity * (0.91 + 0.08 * r))
			img.set_pixel(x, y, color)

	return ImageTexture.create_from_image(img)
