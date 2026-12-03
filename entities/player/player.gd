extends CharacterBody3D

signal rules_note_lowered

enum InspectFocus {
	BOTH,
	WATCH,
	SHEET,
}

const SPEED: float = 2.2
const RUN_SPEED: float = 4.2
const ACCELERATION: float = 10.0
const DECELERATION: float = 12.0
const MOUSE_SENSITIVITY: float = 0.002
const MAX_PITCH_DEGREES: float = 80.0

const BOB_WALK_FREQ: float = 4.4
const BOB_RUN_FREQ: float = 6.8
const BOB_WALK_AMP_Y: float = 0.032
const BOB_RUN_AMP_Y: float = 0.056
const BOB_WALK_AMP_X: float = 0.018
const BOB_RUN_AMP_X: float = 0.034
const BOB_WALK_ROLL: float = 0.009
const BOB_RUN_ROLL: float = 0.019
const STRAFE_TILT: float = 0.014
const IDLE_BREATH_FREQ: float = 1.6
const IDLE_BREATH_AMP: float = 0.004
const BOB_SMOOTH_SPEED: float = 10.0

const BOX_CARRY_SPEED_MULT: float = 0.88
const BOX_BOB_AMP_X: float = 0.018
const BOX_BOB_AMP_Y: float = 0.024
const BOX_RUN_BOB_MULT: float = 1.75
const BOX_LOOK_SWAY_POS: float = 0.0014
const BOX_LOOK_SWAY_ROT: float = 0.0022
const BOX_SWAY_SMOOTH: float = 9.0
const COFFEE_MAX_SIPS: int = 10
const STEP_STRIDE_WALK: float = 1.18
const STEP_STRIDE_RUN: float = 1.42
const STEP_MIN_PITCH_DELTA: float = 0.03

const STAMINA_MAX: float = 100.0
const STAMINA_DRAIN_PER_SEC: float = 24.0
const STAMINA_CARRY_DRAIN_MULT: float = 1.25
const STAMINA_REGEN_DELAY: float = 1.05
const STAMINA_REGEN_WALK_PER_SEC: float = 20.0
const STAMINA_REGEN_IDLE_PER_SEC: float = 28.0
const STAMINA_EXHAUSTED_RECOVERY: float = 25.0
const STAMINA_COFFEE_RESTORE: float = 25.0
const SANITY_COFFEE_RESTORE: float = 2.5
const SPRINT_FOV_BOOST: float = 3.8

@export_group("Audio Foley")
@export var sfx_box_pickup: AudioStream
@export var sfx_box_drop: AudioStream
@export var sfx_bottle_pickup: AudioStream
@export var sfx_bottle_place: AudioStream
@export var sfx_chips_pickup: AudioStream
@export var sfx_chips_place: AudioStream
@export var sfx_coffee_pickup: AudioStream
@export var sfx_coffee_sip: AudioStream
@export var sfx_paper_pickup: AudioStream

@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight
@onready var audio_steps: AudioStreamPlayer3D = $AudioPlayerSteps
@onready var interact_ray: RayCast3D = $Camera3D/RayCast3D
@onready var reticle_dot: Panel = $HUD/ReticleDot
@onready var reticle_ring: Panel = $HUD/ReticleRing
@onready var interact_prompt: PanelContainer = $HUD/InteractPrompt
@onready var key_badge: PanelContainer = $HUD/InteractPrompt/HBoxPrompt/KeyBadge
@onready var key_label: Label = $HUD/InteractPrompt/HBoxPrompt/KeyBadge/KeyLabel
@onready var prompt_label: Label = $HUD/InteractPrompt/HBoxPrompt/PromptLabel
@onready var held_box_label: Label = get_node_or_null("HUD/HeldBoxLabel")
@onready var stamina_bar: ProgressBar = get_node_or_null("HUD/StaminaBar")
@onready var held_box_node: Node3D = get_node_or_null("Camera3D/HeldBox")
@onready var held_coffee_node: Node3D = get_node_or_null("Camera3D/HeldCoffee")
@onready var held_coffee_steam: GPUParticles3D = get_node_or_null("Camera3D/HeldCoffee/CoffeeSteam")
@onready var watch_rig: Node3D = get_node_or_null("Camera3D/WatchRig")
@onready var watch_time_label: Label3D = get_node_or_null("Camera3D/WatchRig/WatchCase/WatchTimeLabel")
@onready var held_rules_sheet: Node3D = get_node_or_null("Camera3D/HeldRulesSheet")
@onready var sheet_body_3d: Label3D = get_node_or_null("Camera3D/HeldRulesSheet/SheetBody3D")
@onready var held_phone_rig: Node3D = get_node_or_null("Camera3D/HeldPhoneRig")
@onready var phone_caller_label: Label3D = get_node_or_null("Camera3D/HeldPhoneRig/PhoneCallerLabel")
@onready var phone_status_label: Label3D = get_node_or_null("Camera3D/HeldPhoneRig/PhoneStatusLabel")
@onready var phone_speaker_label: Label3D = get_node_or_null("Camera3D/HeldPhoneRig/PhoneSpeakerLabel")
@onready var phone_screen_light: OmniLight3D = get_node_or_null("Camera3D/HeldPhoneRig/PhoneScreenLight")
@onready var held_box_label_top: Label3D = get_node_or_null("Camera3D/HeldBox/BoxMesh/LabelTop")
@onready var held_box_label_back: Label3D = get_node_or_null("Camera3D/HeldBox/BoxMesh/LabelBack")
@onready var audio_interact: AudioStreamPlayer3D = get_node_or_null("AudioPlayerInteract")
@onready var audio_box: AudioStreamPlayer3D = get_node_or_null("AudioPlayerBox")
@onready var audio_flashlight: AudioStreamPlayer3D = get_node_or_null("AudioPlayerFlashlight")
@onready var player_character: PlayerCharacter = get_node_or_null("PlayerCharacter") as PlayerCharacter
@onready var animation_player: AnimationPlayer = get_node_or_null("AnimationPlayer") as AnimationPlayer
@onready var animation_player_legs: AnimationPlayer = get_node_or_null("AnimationPlayerLegs") as AnimationPlayer

var current_interactable: Interactable = null
var held_box_product: String = ""
var held_box_units: int = 0
var held_box_capacity: int = 24
var _held_box_default_pos: Vector3 = Vector3(0.02, -0.35, -0.54)
var _held_box_default_rot: Vector3 = Vector3.ZERO
var _box_look_delta: Vector2 = Vector2.ZERO
var _box_sway_pos: Vector3 = Vector3.ZERO
var _box_sway_rot: Vector3 = Vector3.ZERO
var _box_action_offset: Vector3 = Vector3.ZERO
var _box_action_tween: Tween = null
var _lever_anim_active: bool = false
var _lever_anim_tween: Tween = null

var holding_coffee: bool = false
var coffee_sips: int = 0
var _coffee_sipping: bool = false
var _coffee_default_pos: Vector3 = Vector3(0.22, -0.21, -0.4)
var _coffee_default_rot: Vector3 = Vector3.ZERO
var _coffee_sway_pos: Vector3 = Vector3.ZERO
var _coffee_sway_rot: Vector3 = Vector3.ZERO
var _coffee_action_offset: Vector3 = Vector3.ZERO
var _coffee_action_rot: Vector3 = Vector3.ZERO
var _coffee_tween: Tween = null

var _prompt_alpha: float = 0.0
var _prompt_visible_target: bool = false
var _prompt_is_blocked: bool = false
var _ring_pulse: float = 0.0

var _camera_base_pos: Vector3 = Vector3.ZERO
var _bob_time: float = 0.0
var _idle_time: float = 0.0
var _step_distance: float = 0.0
var _last_step_pitch: float = 1.0
var _step_alt_sign: float = 1.0
var _default_interact_stream: AudioStream = null
var _sfx_rng := RandomNumberGenerator.new()
var has_rules_note: bool = false
var _checking_watch: bool = false
var _inspect_focus: InspectFocus = InspectFocus.BOTH
var _watch_up_pos: Vector3 = Vector3(-0.14, -0.13, -0.32)
var _watch_up_rot: Vector3 = Vector3.ZERO
var _sheet_up_pos: Vector3 = Vector3(0.16, -0.03, -0.36)
var _sheet_up_rot: Vector3 = Vector3.ZERO
var _sheet_zoom: float = 0.0
var _sheet_pan_y: float = 0.0
var _watch_zoom: float = 0.0
var _default_camera_fov: float = 75.0
var _watch_tween: Tween = null
var _shift_minutes: float = 0.0
var _external_clock_driven: bool = false
var _phone_call_active: bool = false
var _phone_call_elapsed: float = 0.0

var _stamina: float = STAMINA_MAX
var _stamina_regen_timer: float = 0.0
var _is_exhausted: bool = false
var _is_sprinting: bool = false
var _gamepad_sprint_toggled: bool = false
var _stamina_bar_alpha: float = 0.0
var _stamina_fill_style: StyleBoxFlat = null
var _stamina_pulse: float = 0.0


func play_interact_sound(pitch: float = 1.0) -> void:
	if audio_interact:
		if _default_interact_stream != null:
			audio_interact.stream = _default_interact_stream
		audio_interact.pitch_scale = pitch
		audio_interact.play()


func play_product_sound(product_name: String, is_placing: bool = false) -> void:
	if audio_interact == null:
		return
	var lower: String = product_name.to_lower()
	var chosen: AudioStream = null
	if (
		lower.contains("coca")
		or lower.contains("pepsi")
		or lower.contains("agua")
		or lower.contains("ciel")
		or lower.contains("corona")
		or lower.contains("jugo")
		or lower.contains("valle")
		or lower.contains("leche")
		or lower.contains("lala")
		or lower.contains("powerade")
		or lower.contains("cloro")
		or lower.contains("shampoo")
		or lower.contains("detergente")
		or lower.contains("aceite")
		or lower.contains("bebida")
	):
		chosen = sfx_bottle_place if is_placing else sfx_bottle_pickup
	elif (
		lower.contains("cheetos")
		or lower.contains("sabritas")
		or lower.contains("papas")
		or lower.contains("frijol")
		or lower.contains("arroz")
		or lower.contains("azúcar")
		or lower.contains("azucar")
		or lower.contains("pan")
		or lower.contains("bimbo")
		or lower.contains("papel")
	):
		chosen = sfx_chips_place if is_placing else sfx_chips_pickup
	elif lower.contains("cereal"):
		chosen = sfx_box_drop if is_placing else sfx_box_pickup
	elif lower.contains("caf"):
		chosen = sfx_coffee_pickup

	if chosen != null:
		audio_interact.stream = chosen
		audio_interact.pitch_scale = _sfx_rng.randf_range(0.95, 1.05)
		audio_interact.play()
	else:
		play_interact_sound(_sfx_rng.randf_range(0.96, 1.06))


func play_held_box_feedback() -> void:
	if not held_box_node or not held_box_node.visible:
		return
	if _box_action_tween and _box_action_tween.is_valid():
		_box_action_tween.kill()
	_box_action_tween = create_tween()
	_box_action_tween.tween_property(self, "_box_action_offset", Vector3(0.0, -0.05, 0.04), 0.07).set_ease(Tween.EASE_OUT)
	_box_action_tween.tween_property(self, "_box_action_offset", Vector3.ZERO, 0.14).set_ease(Tween.EASE_IN_OUT)


func set_held_box(p_name: String, units: int = 24, capacity: int = 24) -> void:
	if not p_name.is_empty() and holding_coffee:
		drop_coffee(true)
	var was_holding: bool = not held_box_product.is_empty()
	held_box_product = p_name
	held_box_units = units
	held_box_capacity = capacity
	_update_held_box_ui()
	if not held_box_product.is_empty():
		if audio_box:
			if sfx_box_pickup != null:
				audio_box.stream = sfx_box_pickup
			audio_box.pitch_scale = _sfx_rng.randf_range(0.96, 1.06)
			audio_box.play()
		if not was_holding:
			_play_held_box_pickup_anim()
		else:
			play_held_box_feedback()
	elif was_holding:
		if audio_box:
			if sfx_box_drop != null:
				audio_box.stream = sfx_box_drop
			audio_box.pitch_scale = _sfx_rng.randf_range(0.94, 1.04)
			audio_box.play()


func _play_held_box_pickup_anim() -> void:
	if _box_action_tween and _box_action_tween.is_valid():
		_box_action_tween.kill()
	_box_action_offset = Vector3(0.0, -0.22, 0.08)
	_box_action_tween = create_tween()
	_box_action_tween.tween_property(self, "_box_action_offset", Vector3.ZERO, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func use_held_box_units(amount: int) -> int:
	if held_box_product.is_empty() or held_box_units <= 0:
		return 0
	var used: int = mini(amount, held_box_units)
	held_box_units -= used
	_update_held_box_ui()
	play_interact_sound(1.2)
	play_held_box_feedback()
	return used


func pickup_coffee() -> void:
	if not held_box_product.is_empty():
		set_held_box("", 0, 0)
	holding_coffee = true
	coffee_sips = COFFEE_MAX_SIPS
	_coffee_sipping = false
	if held_coffee_node:
		held_coffee_node.visible = true
	if held_coffee_steam:
		held_coffee_steam.emitting = true
	if _coffee_tween and _coffee_tween.is_valid():
		_coffee_tween.kill()
	_coffee_action_offset = Vector3(0.0, -0.22, 0.06)
	_coffee_action_rot = Vector3.ZERO
	_coffee_tween = create_tween()
	_coffee_tween.tween_property(self, "_coffee_action_offset", Vector3.ZERO, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	play_product_sound("Café", false)
	_update_held_box_ui()


func drop_coffee(silent: bool = false) -> void:
	if not holding_coffee:
		return
	holding_coffee = false
	coffee_sips = 0
	_coffee_sipping = false
	if _coffee_tween and _coffee_tween.is_valid():
		_coffee_tween.kill()
	_coffee_action_offset = Vector3.ZERO
	_coffee_action_rot = Vector3.ZERO
	if held_coffee_node:
		held_coffee_node.visible = false
	if held_coffee_steam:
		held_coffee_steam.emitting = false
	if not silent:
		play_interact_sound(0.86)
	_update_held_box_ui()


func enter_death_cinematic() -> void:
	set_physics_process(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	velocity = Vector3.ZERO
	if audio_steps and audio_steps.playing:
		audio_steps.stop()
	var body_node: Node3D = get_node_or_null("PlayerCharacter") as Node3D
	if body_node:
		body_node.visible = false
	if held_box_node:
		held_box_node.visible = false
	if held_coffee_node:
		held_coffee_node.visible = false
	if held_coffee_steam:
		held_coffee_steam.emitting = false
	if watch_rig:
		watch_rig.visible = false
	if held_rules_sheet:
		held_rules_sheet.visible = false
	if held_phone_rig:
		held_phone_rig.visible = false
	var hud_layer: CanvasLayer = get_node_or_null("HUD") as CanvasLayer
	if hud_layer:
		hud_layer.visible = false


func _take_coffee_sip() -> void:
	if not holding_coffee or _coffee_sipping or coffee_sips <= 0:
		return
	_coffee_sipping = true
	if _coffee_tween and _coffee_tween.is_valid():
		_coffee_tween.kill()
	_coffee_tween = create_tween()
	_coffee_tween.set_parallel(true)
	_coffee_tween.tween_property(self, "_coffee_action_offset", Vector3(-0.14, 0.12, 0.14), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_coffee_tween.tween_property(self, "_coffee_action_rot", Vector3(0.5, 0.08, 0.24), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_coffee_tween.chain().tween_callback(func() -> void:
		if audio_interact and sfx_coffee_sip:
			audio_interact.stream = sfx_coffee_sip
			audio_interact.pitch_scale = _sfx_rng.randf_range(0.96, 1.04)
			audio_interact.play()
		else:
			play_interact_sound(1.32)
	)
	_coffee_tween.tween_property(self, "_coffee_action_rot", Vector3(0.64, 0.1, 0.28), 1.05).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_coffee_tween.chain().tween_callback(func() -> void:
		coffee_sips = maxi(coffee_sips - 1, 0)
		_stamina = minf(STAMINA_MAX, _stamina + STAMINA_COFFEE_RESTORE)
		if _stamina >= STAMINA_EXHAUSTED_RECOVERY:
			_is_exhausted = false
		SanityPacing.change_sanity(get_tree(), SANITY_COFFEE_RESTORE)
		_update_held_box_ui()
	)
	if coffee_sips <= 1:
		_coffee_tween.chain().tween_property(self, "_coffee_action_offset", Vector3(0.0, -0.28, 0.04), 0.45).set_ease(Tween.EASE_IN)
		_coffee_tween.chain().tween_callback(func() -> void:
			drop_coffee(true)
		)
	else:
		_coffee_tween.chain().set_parallel(true)
		_coffee_tween.tween_property(self, "_coffee_action_offset", Vector3.ZERO, 0.48).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		_coffee_tween.tween_property(self, "_coffee_action_rot", Vector3.ZERO, 0.48).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		_coffee_tween.chain().tween_callback(func() -> void:
			_coffee_sipping = false
		)


func _update_held_box_ui() -> void:
	if held_box_label:
		var use_gp: bool = GameSettings.is_using_gamepad
		if _checking_watch:
			var watch_btn: String = GameSettings.get_prompt_label("inspect_watch") if use_gp else "Clic Izq"
			var sheet_btn: String = GameSettings.get_prompt_label("inspect_sheet") if use_gp else "Clic Der"
			var lower_btn: String = GameSettings.get_prompt_label("check_watch")
			if _inspect_focus == InspectFocus.SHEET:
				if use_gp:
					var triggers: String = GameSettings.get_trigger_pair_label()
					held_box_label.text = "[%s: Zoom]   [Stick Der: Subir-Bajar hoja]   [%s: Alejar]   [%s: Bajar]" % [triggers, sheet_btn, lower_btn]
				else:
					held_box_label.text = "[Rueda: Zoom]   [Mouse / W-S: Subir-Bajar hoja]   [Clic Der: Alejar]   [%s: Bajar]" % lower_btn
			elif _inspect_focus == InspectFocus.WATCH:
				if use_gp:
					var triggers: String = GameSettings.get_trigger_pair_label()
					if has_rules_note:
						held_box_label.text = "[%s: Zoom reloj]   [%s: Alejar]   [%s: Leer hoja]   [%s: Bajar]" % [triggers, watch_btn, sheet_btn, lower_btn]
					else:
						held_box_label.text = "[%s: Zoom reloj]   [%s: Alejar]   [%s: Bajar]" % [triggers, watch_btn, lower_btn]
				else:
					if has_rules_note:
						held_box_label.text = "[Rueda: Zoom reloj]   [Clic Izq: Alejar]   [Clic Der: Leer hoja]   [%s: Bajar]" % lower_btn
					else:
						held_box_label.text = "[Rueda: Zoom reloj]   [Clic Izq: Alejar]   [%s: Bajar]" % lower_btn
			elif has_rules_note:
				held_box_label.text = "[%s: Acercar reloj]   [%s: Leer hoja]   [%s: Bajar]" % [watch_btn, sheet_btn, lower_btn]
			else:
				held_box_label.text = "[%s: Acercar reloj]   [%s: Bajar]" % [watch_btn, lower_btn]
			held_box_label.visible = true
			return
		var drop_btn: String = GameSettings.get_prompt_label("drop_box")
		if not held_box_product.is_empty():
			if held_box_units > 0:
				held_box_label.text = "Cargando: Caja de " + held_box_product + " (" + str(held_box_units) + "/" + str(held_box_capacity) + ")  [" + drop_btn + ": Soltar]"
			else:
				held_box_label.text = "Cargando: Caja de " + held_box_product + " (VACÍA 0/" + str(held_box_capacity) + ")  [" + drop_btn + ": Soltar]"
			held_box_label.visible = true
		elif holding_coffee:
			var sip_btn: String = GameSettings.get_prompt_label("inspect_watch") if use_gp else "Clic Izq"
			held_box_label.text = "Café caliente (%d/%d sorbos)  [%s: Beber  ·  %s: Soltar]" % [coffee_sips, COFFEE_MAX_SIPS, sip_btn, drop_btn]
			held_box_label.visible = true
		else:
			held_box_label.visible = false

	if held_box_node:
		if held_box_product.is_empty():
			held_box_node.visible = false
		else:
			held_box_node.visible = true
			if held_box_label_top:
				held_box_label_top.text = held_box_product + "\n(" + str(held_box_units) + "/" + str(held_box_capacity) + ")"
			if held_box_label_back:
				held_box_label_back.text = held_box_product


func _process(delta: float) -> void:
	_detect_interactable()
	_update_interaction_hud(delta)
	_update_stamina_hud(delta)


func _detect_interactable() -> void:
	var looking_at_interactable: bool = false

	if interact_ray.is_colliding():
		var collider: Object = interact_ray.get_collider()
		var interactable: Interactable = _find_interactable(collider)

		if interactable:
			looking_at_interactable = true
			if current_interactable != interactable:
				_clear_interactable()
				current_interactable = interactable

			current_interactable.set_looking(true, self)
			var msg: String = current_interactable.prompt_message
			var is_blocked: bool = (
				msg.begins_with("Agotado")
				or msg.ends_with("(Lleno)")
				or msg.begins_with("Caja vacía")
				or msg.begins_with("Puerta cerrada")
			)
			var can_act: bool = not is_blocked and current_interactable.can_execute_action(self)
			_prompt_visible_target = true
			_prompt_is_blocked = is_blocked
			if key_badge:
				key_badge.visible = can_act
			if key_label and can_act:
				key_label.text = GameSettings.get_prompt_label("interact")
			if prompt_label:
				prompt_label.text = msg if not msg.is_empty() else "Interactuar"
		else:
			_clear_interactable()
	else:
		_clear_interactable()

	if current_interactable and not looking_at_interactable:
		current_interactable.set_looking(false)


func _update_interaction_hud(delta: float) -> void:
	var target: float = 1.0 if _prompt_visible_target else 0.0
	var smooth: float = 1.0 - exp(-16.0 * delta)
	_prompt_alpha = lerpf(_prompt_alpha, target, smooth)
	_ring_pulse = lerpf(_ring_pulse, 0.0, 1.0 - exp(-14.0 * delta))

	var accent: Color = Color(0.92, 0.34, 0.3, 1.0) if _prompt_is_blocked else Color(0.96, 0.94, 0.88, 1.0)
	if reticle_dot:
		reticle_dot.modulate = Color(accent.r, accent.g, accent.b, lerpf(0.38, 0.95, _prompt_alpha))
	if reticle_ring:
		reticle_ring.modulate = Color(accent.r, accent.g, accent.b, _prompt_alpha * 0.9)
		var ring_scale: float = lerpf(0.65, 1.0, _prompt_alpha) + _ring_pulse
		reticle_ring.scale = Vector2(ring_scale, ring_scale)
	if interact_prompt:
		interact_prompt.modulate.a = _prompt_alpha
		interact_prompt.visible = _prompt_alpha > 0.01
		var prompt_y: float = lerpf(32.0, 22.0, _prompt_alpha)
		interact_prompt.offset_top = prompt_y
		interact_prompt.offset_bottom = prompt_y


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
	_prompt_visible_target = false
	_prompt_is_blocked = false


func _ready() -> void:
	_sfx_rng.randomize()
	GameSettings.ensure_initialized()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if stamina_bar:
		var base_fill: StyleBox = stamina_bar.get_theme_stylebox("fill")
		if base_fill is StyleBoxFlat:
			_stamina_fill_style = base_fill.duplicate() as StyleBoxFlat
			stamina_bar.add_theme_stylebox_override("fill", _stamina_fill_style)
	_camera_base_pos = camera.position
	_default_camera_fov = camera.fov
	if audio_interact:
		_default_interact_stream = audio_interact.stream
	if held_box_node:
		_held_box_default_pos = held_box_node.position
		_held_box_default_rot = held_box_node.rotation
	if held_coffee_node:
		_coffee_default_pos = held_coffee_node.position
		_coffee_default_rot = held_coffee_node.rotation
		held_coffee_node.visible = false
	if held_coffee_steam:
		held_coffee_steam.emitting = false
	if watch_rig:
		_watch_up_pos = watch_rig.position
		_watch_up_rot = watch_rig.rotation
		watch_rig.visible = false
	if held_rules_sheet:
		_disable_cast_shadows_recursive(held_rules_sheet)
		_sheet_up_pos = held_rules_sheet.position
		_sheet_up_rot = held_rules_sheet.rotation
		held_rules_sheet.visible = false
	if held_phone_rig:
		held_phone_rig.visible = false
	call_deferred("_attach_items_to_real_hands")
	if animation_player and animation_player.has_animation(&"Idle"):
		animation_player.play(&"Idle")
	if animation_player_legs and animation_player_legs.has_animation(&"LegsIdle"):
		animation_player_legs.play(&"LegsIdle")
	_populate_rules_sheet()
	_update_watch_clock_label()


func pickup_rules_note() -> void:
	has_rules_note = true
	_populate_rules_sheet()
	_set_checking_watch(true)


func _populate_rules_sheet() -> void:
	if sheet_body_3d == null:
		return
	var lines: PackedStringArray = PackedStringArray()
	for rule: Dictionary in HorrorRulesData.get_rules():
		var title: String = String(rule.get("title", ""))
		var desc: String = String(rule.get("description", ""))
		lines.append(title + "\n" + desc)
	sheet_body_3d.text = "\n".join(lines)


func _get_watch_anim_prefix() -> String:
	if has_rules_note:
		return "Watch"
	if _phone_call_active:
		return "WatchPhone"
	return "WatchOnly"


func _set_checking_watch(active: bool) -> void:
	if _checking_watch == active:
		return
	var prev_focus: InspectFocus = _inspect_focus
	_checking_watch = active
	_inspect_focus = InspectFocus.BOTH
	_sheet_zoom = 0.0
	_sheet_pan_y = 0.0
	_watch_zoom = 0.0
	if _watch_tween and _watch_tween.is_valid():
		_watch_tween.kill()

	var sheet_down_pos: Vector3 = _sheet_up_pos + Vector3(0.1, -0.38, 0.08)
	var prefix: String = _get_watch_anim_prefix()

	if active:
		_update_watch_clock_label()
		if _phone_call_active and held_phone_rig:
			held_phone_rig.visible = not has_rules_note
		if has_rules_note and audio_interact and sfx_paper_pickup:
			audio_interact.stream = sfx_paper_pickup
			audio_interact.pitch_scale = _sfx_rng.randf_range(0.95, 1.05)
			audio_interact.play()
		var raise_anim := StringName(prefix + "Raise")
		var idle_anim := StringName(prefix + "Idle")
		if animation_player and animation_player.has_animation(raise_anim):
			animation_player.speed_scale = 1.0
			animation_player.clear_queue()
			animation_player.play(raise_anim, 0.16)
			if animation_player.has_animation(idle_anim):
				animation_player.queue(idle_anim)
		if held_rules_sheet and has_rules_note:
			_attach_sheet_to_right_hand()
			held_rules_sheet.visible = true
	else:
		var lower_anim := StringName(prefix + "Lower")
		if _phone_call_active:
			if held_phone_rig:
				held_phone_rig.visible = true
			if animation_player:
				animation_player.speed_scale = 1.0
				animation_player.clear_queue()
				if not has_rules_note and animation_player.has_animation(&"WatchPhoneLower"):
					animation_player.play(&"WatchPhoneLower", 0.16)
				elif animation_player.has_animation(&"PhoneRaise"):
					animation_player.play(&"PhoneRaise", 0.18)
				if animation_player.has_animation(&"PhoneIdle"):
					animation_player.queue(&"PhoneIdle")
		elif prev_focus != InspectFocus.SHEET and animation_player and animation_player.has_animation(lower_anim):
			animation_player.clear_queue()
			animation_player.play(lower_anim, 0.16)
			if animation_player.has_animation(&"Idle"):
				animation_player.queue(&"Idle")
		if held_rules_sheet and held_rules_sheet.visible:
			if held_rules_sheet.get_parent() == camera:
				_watch_tween = create_tween()
				_watch_tween.tween_property(held_rules_sheet, "position", sheet_down_pos, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				_watch_tween.tween_callback(func() -> void:
					if not _checking_watch and held_rules_sheet:
						held_rules_sheet.visible = false
						_attach_sheet_to_right_hand()
						if has_rules_note:
							rules_note_lowered.emit()
				)
			else:
				_watch_tween = create_tween()
				_watch_tween.tween_interval(0.24)
				_watch_tween.tween_callback(func() -> void:
					if not _checking_watch and held_rules_sheet:
						held_rules_sheet.visible = false
						if has_rules_note:
							rules_note_lowered.emit()
				)
		elif has_rules_note:
			rules_note_lowered.emit()
	_update_held_box_ui()


func _attach_sheet_to_right_hand() -> void:
	if held_rules_sheet == null or player_character == null:
		return
	var right_hand: BoneAttachment3D = player_character.get_right_hand_attachment()
	if right_hand == null:
		return
	var s: float = player_character.get_skeleton_scale_compensation()
	if held_rules_sheet.get_parent() != right_hand:
		held_rules_sheet.reparent(right_hand, false)
	held_rules_sheet.position = Vector3(-0.048, 0.082, -0.112) * s
	var hand_to_paper := Basis(
		Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, 1.0, 0.0),
		Vector3(-1.0, 0.0, 0.0)
	)
	var upright_tilt := Basis(Vector3.BACK, deg_to_rad(-24.0))
	held_rules_sheet.basis = hand_to_paper * upright_tilt * Basis.from_scale(Vector3(s, s, s))


func _set_inspect_focus(new_focus: InspectFocus) -> void:
	if new_focus == InspectFocus.SHEET and not has_rules_note:
		return
	var prev_focus: InspectFocus = _inspect_focus
	if prev_focus == new_focus:
		return
	_inspect_focus = new_focus
	_sheet_zoom = 0.0
	_sheet_pan_y = 0.0
	_watch_zoom = 0.0

	if held_rules_sheet and has_rules_note:
		if new_focus == InspectFocus.SHEET:
			if camera and held_rules_sheet.get_parent() != camera:
				held_rules_sheet.reparent(camera, true)
			held_rules_sheet.visible = true
		elif new_focus == InspectFocus.WATCH:
			_attach_sheet_to_right_hand()
			held_rules_sheet.visible = false
		else:
			_attach_sheet_to_right_hand()
			held_rules_sheet.visible = true

	var prefix: String = _get_watch_anim_prefix()
	if animation_player:
		animation_player.clear_queue()
		if new_focus == InspectFocus.WATCH:
			if _phone_call_active and held_phone_rig:
				held_phone_rig.visible = false
			if animation_player.has_animation(&"WatchZoomIn"):
				animation_player.play(&"WatchZoomIn", 0.18)
				if animation_player.has_animation(&"WatchZoomIdle"):
					animation_player.queue(&"WatchZoomIdle")
		elif new_focus == InspectFocus.SHEET:
			if _phone_call_active and held_phone_rig:
				held_phone_rig.visible = false
			var lower_anim := StringName(prefix + "Lower")
			if prev_focus != InspectFocus.SHEET and animation_player.has_animation(lower_anim):
				animation_player.play(lower_anim, 0.18)
				if animation_player.has_animation(&"Idle"):
					animation_player.queue(&"Idle")
		else:
			if _phone_call_active and held_phone_rig:
				held_phone_rig.visible = not has_rules_note
			var idle_anim := StringName(prefix + "Idle")
			var raise_anim := StringName(prefix + "Raise")
			if prev_focus == InspectFocus.WATCH:
				if has_rules_note and animation_player.has_animation(&"WatchZoomOut"):
					animation_player.play(&"WatchZoomOut", 0.15)
					if animation_player.has_animation(idle_anim):
						animation_player.queue(idle_anim)
				elif animation_player.has_animation(idle_anim):
					animation_player.play(idle_anim, 0.2)
			elif prev_focus == InspectFocus.SHEET and animation_player.has_animation(raise_anim):
				animation_player.play(raise_anim, 0.18)
				if animation_player.has_animation(idle_anim):
					animation_player.queue(idle_anim)
	_update_held_box_ui()


func _update_inspect_hands(delta: float) -> void:
	if not _checking_watch:
		return
	if _inspect_focus != InspectFocus.SHEET or not has_rules_note:
		return
	var blend: float = 1.0 - exp(-12.0 * delta)
	var key_pan: float = Input.get_axis("move_backward", "move_forward")
	if absf(key_pan) > 0.05:
		_sheet_pan_y = clampf(_sheet_pan_y - key_pan * delta * 0.26, -0.14, 0.16)
	var sheet_target_pos := Vector3(0.0, _sheet_pan_y, -0.23 + _sheet_zoom)
	if held_rules_sheet and held_rules_sheet.visible and held_rules_sheet.get_parent() == camera:
		held_rules_sheet.position = held_rules_sheet.position.lerp(sheet_target_pos, blend)
		held_rules_sheet.rotation = held_rules_sheet.rotation.lerp(Vector3.ZERO, blend)
		held_rules_sheet.scale = held_rules_sheet.scale.lerp(Vector3.ONE, blend)


func _update_inspect_camera_fov(delta: float) -> void:
	if camera == null:
		return
	var target_fov: float = _default_camera_fov
	if _checking_watch and _inspect_focus == InspectFocus.WATCH:
		target_fov = clampf(56.0 - _watch_zoom * 16.0, 38.0, 64.0)
	elif _is_sprinting:
		target_fov = _default_camera_fov + SPRINT_FOV_BOOST
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-10.0 * delta))


func _update_gamepad_look(delta: float) -> void:
	if SceneManager.is_input_locked or _lever_anim_active or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return
	var dev: int = GameSettings.active_gamepad_device
	var rx: float = Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X)
	var ry: float = Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)
	var look_vec := Vector2(rx, ry)
	if look_vec.length() < 0.18:
		look_vec = Vector2.ZERO
	else:
		var mag: float = (look_vec.length() - 0.18) / 0.82
		look_vec = look_vec.normalized() * (mag * mag)

	if _checking_watch and _inspect_focus == InspectFocus.SHEET:
		if absf(look_vec.y) > 0.01:
			_sheet_pan_y = clampf(_sheet_pan_y + look_vec.y * delta * 0.32, -0.14, 0.16)
		var zoom_in: float = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT)
		var zoom_out: float = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT)
		var zoom_delta: float = (zoom_in if zoom_in > 0.15 else 0.0) - (zoom_out if zoom_out > 0.15 else 0.0)
		if absf(zoom_delta) > 0.01:
			_sheet_zoom = clampf(_sheet_zoom + zoom_delta * delta * 0.22, -0.08, 0.1)
		return
	elif _checking_watch and _inspect_focus == InspectFocus.WATCH:
		var w_zoom_in: float = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT)
		var w_zoom_out: float = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT)
		var w_delta: float = (w_zoom_in if w_zoom_in > 0.15 else 0.0) - (w_zoom_out if w_zoom_out > 0.15 else 0.0)
		if absf(w_delta) > 0.01:
			_watch_zoom = clampf(_watch_zoom + w_delta * delta * 1.4, -0.5, 1.0)

	if look_vec == Vector2.ZERO:
		return
	var sens: float = GameSettings.gamepad_sensitivity
	var y_dir: float = -1.0 if GameSettings.invert_y else 1.0
	rotate_y(-look_vec.x * sens * delta)
	camera.rotation.x = clampf(
		camera.rotation.x - look_vec.y * sens * delta * y_dir,
		deg_to_rad(-MAX_PITCH_DEGREES),
		deg_to_rad(MAX_PITCH_DEGREES)
	)
	_box_look_delta += look_vec * 18.0 * delta


func _attach_items_to_real_hands() -> void:
	if player_character == null:
		return
	var s: float = player_character.get_skeleton_scale_compensation()
	if held_phone_rig:
		var right_hand: BoneAttachment3D = player_character.get_right_hand_attachment()
		if right_hand and held_phone_rig.get_parent() != right_hand:
			held_phone_rig.reparent(right_hand, false)
			held_phone_rig.position = Vector3(-0.068, 0.092, 0.002) * s
			held_phone_rig.basis = Basis(
				Vector3(0.0, 0.0, 1.0),
				Vector3(0.0, 1.0, 0.0),
				Vector3(-1.0, 0.0, 0.0)
			) * Basis.from_scale(Vector3(0.86, 0.86, 0.86) * s)
	if watch_rig:
		var left_hand: BoneAttachment3D = player_character.get_left_hand_attachment()
		if left_hand and watch_rig.get_parent() != left_hand:
			watch_rig.reparent(left_hand, false)
			watch_rig.position = Vector3(-0.003, -0.006, -0.004) * s
			watch_rig.basis = Basis(
				Vector3(0.0, 1.0, 0.0),
				Vector3(0.0, 0.0, -1.0),
				Vector3(-1.0, 0.0, 0.0)
			) * Basis.from_scale(Vector3(0.82, 0.82, 0.82) * s)
			watch_rig.visible = true


func set_phone_call_active(active: bool, caller_name: String = "GERENTE", is_creepy: bool = false) -> void:
	if held_phone_rig == null:
		return
	_phone_call_active = active

	if active:
		if _checking_watch:
			_set_checking_watch(false)
		_phone_call_elapsed = 0.0
		if phone_caller_label:
			phone_caller_label.text = caller_name
			phone_caller_label.modulate = Color(1.0, 0.35, 0.35, 1.0) if is_creepy else Color(0.95, 0.97, 1.0, 1.0)
		if phone_status_label:
			phone_status_label.text = "00:00"
			phone_status_label.modulate = Color(1.0, 0.28, 0.28, 1.0) if is_creepy else Color(0.45, 0.95, 0.62, 1.0)
		if phone_speaker_label:
			phone_speaker_label.text = "SIN SEÑAL" if is_creepy else "ALTAVOZ"
		if phone_screen_light:
			phone_screen_light.light_color = Color(1.0, 0.25, 0.25, 1.0) if is_creepy else Color(0.68, 0.84, 1.0, 1.0)
		held_phone_rig.visible = true
		if animation_player and animation_player.has_animation(&"PhoneRaise"):
			animation_player.speed_scale = 1.0
			animation_player.clear_queue()
			animation_player.play(&"PhoneRaise")
			if animation_player.has_animation(&"PhoneIdle"):
				animation_player.queue(&"PhoneIdle")
	else:
		if _checking_watch:
			held_phone_rig.visible = false
		elif animation_player and animation_player.has_animation(&"PhoneLower"):
			animation_player.clear_queue()
			animation_player.play(&"PhoneLower")
			if animation_player.has_animation(&"Idle"):
				animation_player.queue(&"Idle")
			if not animation_player.animation_finished.is_connected(_on_player_animation_finished):
				animation_player.animation_finished.connect(_on_player_animation_finished)
		else:
			held_phone_rig.visible = false


func _on_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == &"PhoneLower" and not _phone_call_active and held_phone_rig:
		held_phone_rig.visible = false


func _update_held_phone(delta: float) -> void:
	if held_phone_rig == null or not held_phone_rig.visible:
		return
	_phone_call_elapsed += delta
	if phone_status_label:
		var total_secs: int = int(_phone_call_elapsed)
		var mins: int = int(_phone_call_elapsed / 60.0)
		var secs: int = total_secs % 60
		phone_status_label.text = "%02d:%02d" % [mins, secs]


func set_shift_minutes(minutes: float) -> void:
	_external_clock_driven = true
	_shift_minutes = clampf(minutes, 0.0, 360.0)
	_update_watch_clock_label()


func _update_watch_clock_label() -> void:
	if watch_time_label == null:
		return
	var total_mins: int = int(_shift_minutes) % 360
	var hour_24: int = int(floor(float(total_mins) / 60.0))
	var display_hour: int = 12 if hour_24 == 0 else hour_24
	var minute: int = total_mins % 60
	watch_time_label.text = "%02d:%02d AM" % [display_hour, minute]


func _unhandled_input(event: InputEvent) -> void:
	if GameSettings.update_input_device(event):
		_update_held_box_ui()
	if SceneManager.is_input_locked or _lever_anim_active:
		return

	if event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
		if audio_flashlight:
			audio_flashlight.pitch_scale = 1.05 if flashlight.visible else 0.92
			audio_flashlight.play()

	if GameSettings.is_using_gamepad and event.is_action_pressed("run"):
		_gamepad_sprint_toggled = not _gamepad_sprint_toggled

	if event.is_action_pressed("check_watch"):
		_set_checking_watch(not _checking_watch)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact") and current_interactable:
		_ring_pulse = 0.32
		current_interactable.interact(self)

	if event.is_action_pressed("drop_box"):
		if not held_box_product.is_empty():
			set_held_box("", 0, 0)
		elif holding_coffee:
			drop_coffee()

	if _checking_watch:
		if event.is_action_pressed("inspect_watch"):
			_set_inspect_focus(InspectFocus.BOTH if _inspect_focus == InspectFocus.WATCH else InspectFocus.WATCH)
			get_viewport().set_input_as_handled()
			return
		elif event.is_action_pressed("inspect_sheet") and has_rules_note:
			_set_inspect_focus(InspectFocus.BOTH if _inspect_focus == InspectFocus.SHEET else InspectFocus.SHEET)
			get_viewport().set_input_as_handled()
			return
	elif holding_coffee and event.is_action_pressed("inspect_watch"):
		_take_coffee_sip()
		get_viewport().set_input_as_handled()
		return

	if _checking_watch and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed:
				if mb.button_index == MOUSE_BUTTON_LEFT:
					_set_inspect_focus(InspectFocus.BOTH if _inspect_focus == InspectFocus.WATCH else InspectFocus.WATCH)
					get_viewport().set_input_as_handled()
					return
				elif mb.button_index == MOUSE_BUTTON_RIGHT and has_rules_note:
					_set_inspect_focus(InspectFocus.BOTH if _inspect_focus == InspectFocus.SHEET else InspectFocus.SHEET)
					get_viewport().set_input_as_handled()
					return
				elif _inspect_focus == InspectFocus.SHEET and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					_sheet_zoom = clampf(_sheet_zoom + 0.022, -0.08, 0.1)
					get_viewport().set_input_as_handled()
					return
				elif _inspect_focus == InspectFocus.SHEET and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					_sheet_zoom = clampf(_sheet_zoom - 0.022, -0.08, 0.1)
					get_viewport().set_input_as_handled()
					return
				elif _inspect_focus == InspectFocus.WATCH and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					_watch_zoom = clampf(_watch_zoom + 0.18, -0.5, 1.0)
					get_viewport().set_input_as_handled()
					return
				elif _inspect_focus == InspectFocus.WATCH and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					_watch_zoom = clampf(_watch_zoom - 0.18, -0.5, 1.0)
					get_viewport().set_input_as_handled()
					return
		elif event is InputEventMouseMotion and _inspect_focus == InspectFocus.SHEET:
			var rel_sheet: Vector2 = (event as InputEventMouseMotion).relative
			_sheet_pan_y = clampf(_sheet_pan_y + rel_sheet.y * 0.00055, -0.14, 0.16)
			get_viewport().set_input_as_handled()
			return

	if (
		event is InputEventMouseButton
		and event.pressed
		and event.button_index == MOUSE_BUTTON_LEFT
		and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
		and holding_coffee
	):
		_take_coffee_sip()

	if event is not InputEventMouseMotion or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return

	var relative := (event as InputEventMouseMotion).relative
	_box_look_delta += relative
	var sens: float = GameSettings.mouse_sensitivity
	var y_dir: float = -1.0 if GameSettings.invert_y else 1.0
	rotate_y(-relative.x * sens)
	camera.rotation.x = clampf(
		camera.rotation.x - relative.y * sens * y_dir,
		deg_to_rad(-MAX_PITCH_DEGREES),
		deg_to_rad(MAX_PITCH_DEGREES)
	)


func _physics_process(delta: float) -> void:
	if not _external_clock_driven:
		_shift_minutes += delta * 0.4
	if _checking_watch:
		_update_watch_clock_label()
		_update_inspect_hands(delta)
	_update_inspect_camera_fov(delta)
	_update_gamepad_look(delta)
	if _phone_call_active:
		_update_held_phone(delta)
	if player_character:
		var hide_fp_arms: bool = (
			_checking_watch
			or _phone_call_active
			or holding_coffee
			or not held_box_product.is_empty()
		)
		player_character.set_arms_first_person_hidden(hide_fp_arms)
	if not is_on_floor():
		velocity += get_gravity() * delta

	var controls_locked: bool = SceneManager.is_input_locked or _lever_anim_active or (_checking_watch and _inspect_focus == InspectFocus.SHEET)
	var input_dir: Vector2 = Vector2.ZERO if controls_locked else Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var is_moving_input: bool = direction.length_squared() > 0.001
	if controls_locked or not is_moving_input:
		_gamepad_sprint_toggled = false
	var wants_run: bool = false if controls_locked else (
		_gamepad_sprint_toggled or Input.is_action_pressed("run")
		if GameSettings.is_using_gamepad
		else Input.is_action_pressed("run")
	)
	var is_running: bool = _update_stamina(delta, wants_run, is_moving_input)
	var carry_mult: float = BOX_CARRY_SPEED_MULT if not held_box_product.is_empty() else 1.0
	var target_speed: float = (RUN_SPEED if is_running else SPEED) * carry_mult
	var target_vx: float = direction.x * target_speed
	var target_vz: float = direction.z * target_speed
	var accel_rate: float = ACCELERATION if direction.length_squared() > 0.001 else DECELERATION
	var blend: float = 1.0 - exp(-accel_rate * delta)

	velocity.x = lerpf(velocity.x, target_vx, blend)
	velocity.z = lerpf(velocity.z, target_vz, blend)

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	_update_footsteps(delta, input_dir, horiz_speed, is_running)

	move_and_slide()
	_update_locomotion_animation(horiz_speed, is_running)
	_update_camera_headbob(delta, input_dir, is_running)
	_update_held_box_motion(delta, input_dir, is_running)
	_update_held_coffee_motion(delta, input_dir, is_running)
	if player_character:
		player_character.update_locomotion(
			delta,
			horiz_speed,
			is_running,
			is_on_floor(),
			not held_box_product.is_empty(),
			flashlight.visible or holding_coffee,
			_checking_watch or _phone_call_active or _lever_anim_active
		)


func is_sprinting() -> bool:
	return _is_sprinting


func get_stamina_ratio() -> float:
	return _stamina / STAMINA_MAX


func _update_stamina(delta: float, wants_run: bool, is_moving: bool) -> bool:
	var can_sprint: bool = wants_run and is_moving and is_on_floor() and not _is_exhausted and _stamina > 0.0
	if can_sprint:
		var carry_drain: float = STAMINA_CARRY_DRAIN_MULT if not held_box_product.is_empty() else 1.0
		_stamina = maxf(0.0, _stamina - STAMINA_DRAIN_PER_SEC * carry_drain * delta)
		_stamina_regen_timer = STAMINA_REGEN_DELAY
		if _stamina <= 0.0:
			_is_exhausted = true
			_gamepad_sprint_toggled = false
			can_sprint = false
	else:
		if _stamina_regen_timer > 0.0:
			_stamina_regen_timer = maxf(0.0, _stamina_regen_timer - delta)
		elif _stamina < STAMINA_MAX:
			var regen_rate: float = STAMINA_REGEN_WALK_PER_SEC if is_moving else STAMINA_REGEN_IDLE_PER_SEC
			_stamina = minf(STAMINA_MAX, _stamina + regen_rate * delta)
			if _is_exhausted and _stamina >= STAMINA_EXHAUSTED_RECOVERY:
				_is_exhausted = false
	_is_sprinting = can_sprint
	return can_sprint


func _update_stamina_hud(delta: float) -> void:
	if stamina_bar == null:
		return
	stamina_bar.value = _stamina
	var should_show: bool = _is_sprinting or _stamina < STAMINA_MAX - 0.5
	var target_alpha: float = 1.0 if should_show else 0.0
	_stamina_bar_alpha = lerpf(_stamina_bar_alpha, target_alpha, 1.0 - exp(-10.0 * delta))
	stamina_bar.modulate.a = _stamina_bar_alpha
	stamina_bar.visible = _stamina_bar_alpha > 0.02

	if _stamina_fill_style:
		if _is_exhausted:
			_stamina_pulse += delta * 9.0
			var p: float = sin(_stamina_pulse) * 0.5 + 0.5
			_stamina_fill_style.bg_color = Color(0.88, 0.28, 0.22, lerpf(0.45, 0.92, p))
		elif _stamina < 30.0:
			_stamina_fill_style.bg_color = Color(0.94, 0.66, 0.24, 0.92)
		else:
			_stamina_fill_style.bg_color = Color(0.92, 0.9, 0.84, 0.88)


func _update_locomotion_animation(horiz_speed: float, is_running: bool) -> void:
	var is_moving: bool = is_on_floor() and horiz_speed > 0.2
	var walk_speed_scale: float = 1.45 if is_running else clampf(horiz_speed / SPEED, 0.78, 1.2)

	if animation_player_legs:
		var legs_cur: StringName = animation_player_legs.current_animation
		if is_moving:
			if legs_cur != &"LegsWalk" and animation_player_legs.has_animation(&"LegsWalk"):
				animation_player_legs.play(&"LegsWalk", 0.16)
			animation_player_legs.speed_scale = walk_speed_scale
		else:
			if legs_cur != &"LegsIdle" and animation_player_legs.has_animation(&"LegsIdle"):
				animation_player_legs.play(&"LegsIdle", 0.2)
			animation_player_legs.speed_scale = 1.0

	if animation_player == null:
		return
	var cur: StringName = animation_player.current_animation
	var in_action: bool = (
		_checking_watch
		or _phone_call_active
		or _lever_anim_active
		or (animation_player.is_playing() and cur != &"Idle" and cur != &"Walk")
	)
	if in_action:
		animation_player.speed_scale = 1.0
		return
	if is_moving:
		if cur != &"Walk" and animation_player.has_animation(&"Walk"):
			animation_player.play(&"Walk", 0.18)
		animation_player.speed_scale = walk_speed_scale
	else:
		if cur != &"Idle" and animation_player.has_animation(&"Idle"):
			animation_player.play(&"Idle", 0.22)
		animation_player.speed_scale = 1.0


func _update_footsteps(delta: float, input_dir: Vector2, horiz_speed: float, is_running: bool) -> void:
	if audio_steps == null:
		return
	if not is_on_floor() or input_dir.length_squared() <= 0.01 or horiz_speed <= 0.35:
		_step_distance = 0.0
		return

	_step_distance += horiz_speed * delta
	var stride: float = STEP_STRIDE_RUN if is_running else STEP_STRIDE_WALK
	if _step_distance < stride:
		return
	_step_distance -= stride

	var min_pitch: float = 1.0 if is_running else 0.94
	var max_pitch: float = 1.11 if is_running else 1.06
	var next_pitch: float = _sfx_rng.randf_range(min_pitch, max_pitch)
	for _attempt: int in 4:
		if absf(next_pitch - _last_step_pitch) >= STEP_MIN_PITCH_DELTA:
			break
		next_pitch = _sfx_rng.randf_range(min_pitch, max_pitch)
	next_pitch = clampf(next_pitch + _step_alt_sign * 0.015, min_pitch, max_pitch)
	_step_alt_sign = -_step_alt_sign
	_last_step_pitch = next_pitch

	audio_steps.pitch_scale = next_pitch
	audio_steps.volume_db = _sfx_rng.randf_range(-8.0, -5.5) if is_running else _sfx_rng.randf_range(-13.0, -10.5)
	audio_steps.play()


func _update_camera_headbob(delta: float, input_dir: Vector2, is_running: bool) -> void:
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var smooth: float = 1.0 - exp(-BOB_SMOOTH_SPEED * delta)

	var target_pos: Vector3 = _camera_base_pos
	var target_roll: float = -input_dir.x * STRAFE_TILT

	if is_on_floor() and horiz_speed > 0.2:
		var speed_factor: float = clampf(horiz_speed / SPEED, 0.0, 1.4)
		var inspect_damp: float = 0.35 if _checking_watch else 1.0
		var freq: float = BOB_RUN_FREQ if is_running else BOB_WALK_FREQ
		var amp_y: float = (BOB_RUN_AMP_Y if is_running else BOB_WALK_AMP_Y) * inspect_damp
		var amp_x: float = (BOB_RUN_AMP_X if is_running else BOB_WALK_AMP_X) * inspect_damp
		var roll_amp: float = (BOB_RUN_ROLL if is_running else BOB_WALK_ROLL) * inspect_damp

		_bob_time += delta * freq
		var bob_x: float = cos(_bob_time) * amp_x * minf(speed_factor, 1.0)
		var bob_y: float = -absf(sin(_bob_time)) * amp_y * minf(speed_factor, 1.0)
		target_pos += Vector3(bob_x, bob_y, 0.0)
		target_roll += cos(_bob_time) * roll_amp * minf(speed_factor, 1.0)
	else:
		var breath_freq: float = IDLE_BREATH_FREQ * (2.1 if _is_exhausted else 1.0)
		var breath_amp: float = IDLE_BREATH_AMP * (2.4 if _is_exhausted else 1.0)
		_idle_time += delta * breath_freq
		target_pos.y += sin(_idle_time) * breath_amp

	camera.position = camera.position.lerp(target_pos, smooth)
	camera.rotation.z = lerpf(camera.rotation.z, target_roll, smooth)


func _update_held_box_motion(delta: float, input_dir: Vector2, is_running: bool) -> void:
	if held_box_node == null or not held_box_node.visible:
		_box_look_delta = Vector2.ZERO
		return

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var smooth: float = 1.0 - exp(-BOX_SWAY_SMOOTH * delta)
	var look_sway_x: float = clampf(-_box_look_delta.x * BOX_LOOK_SWAY_POS, -0.045, 0.045)
	var look_sway_y: float = clampf(_box_look_delta.y * BOX_LOOK_SWAY_POS, -0.035, 0.035)
	var look_rot_y: float = clampf(-_box_look_delta.x * BOX_LOOK_SWAY_ROT, -0.1, 0.1)
	var look_rot_x: float = clampf(-_box_look_delta.y * BOX_LOOK_SWAY_ROT, -0.08, 0.08)
	_box_look_delta = Vector2.ZERO

	var target_pos: Vector3 = Vector3(look_sway_x, look_sway_y, 0.0)
	var target_rot: Vector3 = Vector3(look_rot_x, look_rot_y, -input_dir.x * 0.055)

	if is_on_floor() and horiz_speed > 0.2:
		var speed_factor: float = clampf(horiz_speed / SPEED, 0.0, 1.0)
		var run_mult: float = BOX_RUN_BOB_MULT if is_running else 1.0
		var phase: float = _bob_time - 0.35
		target_pos.x += cos(phase) * BOX_BOB_AMP_X * run_mult * speed_factor
		target_pos.y += -absf(sin(phase)) * BOX_BOB_AMP_Y * run_mult * speed_factor
		target_rot.z += cos(phase) * 0.035 * run_mult * speed_factor
		target_rot.x += sin(phase * 2.0) * 0.02 * run_mult * speed_factor
	else:
		target_pos.y += sin(_idle_time) * 0.006
		target_rot.x += cos(_idle_time) * 0.008

	_box_sway_pos = _box_sway_pos.lerp(target_pos, smooth)
	_box_sway_rot = _box_sway_rot.lerp(target_rot, smooth)

	held_box_node.position = _held_box_default_pos + _box_sway_pos + _box_action_offset
	held_box_node.rotation = _held_box_default_rot + _box_sway_rot


func _update_held_coffee_motion(delta: float, input_dir: Vector2, is_running: bool) -> void:
	if held_coffee_node == null or not held_coffee_node.visible:
		return

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var smooth: float = 1.0 - exp(-10.0 * delta)
	var target_pos: Vector3 = Vector3.ZERO
	var target_rot: Vector3 = Vector3(0.0, 0.0, -input_dir.x * 0.045)

	if is_on_floor() and horiz_speed > 0.2:
		var speed_factor: float = clampf(horiz_speed / SPEED, 0.0, 1.0)
		var mult: float = 1.5 if is_running else 1.0
		var phase: float = _bob_time - 0.25
		target_pos.x += cos(phase) * 0.011 * mult * speed_factor
		target_pos.y += -absf(sin(phase)) * 0.014 * mult * speed_factor
		target_rot.z += cos(phase) * 0.025 * mult * speed_factor
	else:
		target_pos.y += sin(_idle_time) * 0.004

	_coffee_sway_pos = _coffee_sway_pos.lerp(target_pos, smooth)
	_coffee_sway_rot = _coffee_sway_rot.lerp(target_rot, smooth)

	held_coffee_node.position = _coffee_default_pos + _coffee_sway_pos + _coffee_action_offset
	held_coffee_node.rotation = _coffee_default_rot + _coffee_sway_rot + _coffee_action_rot


func play_lever_pull_animation(
	lever_grip_world: Vector3,
	turning_on: bool,
	on_activate: Callable,
	look_after_world: Vector3 = Vector3.ZERO,
	has_look_after: bool = false,
) -> void:
	if _lever_anim_active:
		return
	if _checking_watch:
		_set_checking_watch(false)

	_lever_anim_active = true
	if _lever_anim_tween and _lever_anim_tween.is_valid():
		_lever_anim_tween.kill()

	var lever_angles: Vector2 = _compute_look_angles(lever_grip_world)
	var yaw_to_lever: float = rotation.y + wrapf(lever_angles.x - rotation.y, -PI, PI)
	var pitch_to_lever: float = lever_angles.y
	var pitch_kick: float = clampf(
		pitch_to_lever + (0.04 if turning_on else -0.04),
		deg_to_rad(-MAX_PITCH_DEGREES),
		deg_to_rad(MAX_PITCH_DEGREES)
	)

	var lever_anim_name: StringName = &"LeverPullUp" if turning_on else &"LeverPullDown"
	if animation_player and animation_player.has_animation(lever_anim_name):
		animation_player.speed_scale = 1.0
		animation_player.clear_queue()
		animation_player.play(lever_anim_name)
		if animation_player.has_animation(&"Idle"):
			animation_player.queue(&"Idle")

	_lever_anim_tween = create_tween()

	# Phase 1: Look smoothly at the lever handle while AnimationPlayer reaches arm forward
	_lever_anim_tween.set_parallel(true)
	_lever_anim_tween.tween_property(self, "rotation:y", yaw_to_lever, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_lever_anim_tween.tween_property(camera, "rotation:x", pitch_to_lever, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# Phase 2: Trigger lever activation in sync with pull peak
	_lever_anim_tween.chain().tween_callback(func() -> void:
		if on_activate.is_valid():
			on_activate.call()
	)
	_lever_anim_tween.tween_property(camera, "rotation:x", pitch_kick, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Phase 3: Settle pitch while arm retracts
	_lever_anim_tween.chain().tween_property(camera, "rotation:x", pitch_to_lever, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Phase 4: Smoothly look toward where the note lands / light comes on
	if turning_on and has_look_after:
		var after_angles: Vector2 = _compute_look_angles(look_after_world)
		var yaw_after: float = yaw_to_lever + wrapf(after_angles.x - yaw_to_lever, -PI, PI)
		var pitch_after: float = after_angles.y
		_lever_anim_tween.chain().set_parallel(true)
		_lever_anim_tween.tween_property(self, "rotation:y", yaw_after, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_lever_anim_tween.tween_property(camera, "rotation:x", pitch_after, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_lever_anim_tween.chain().tween_interval(0.32)

	_lever_anim_tween.chain().tween_callback(func() -> void:
		_lever_anim_active = false
	)


func _disable_cast_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_disable_cast_shadows_recursive(child)


func _compute_look_angles(target_world: Vector3) -> Vector2:
	var origin: Vector3 = camera.global_position if camera else global_position + Vector3(0.0, 1.48, 0.0)
	var to_target: Vector3 = target_world - origin
	var horiz: float = Vector2(to_target.x, to_target.z).length()
	var yaw: float = atan2(-to_target.x, -to_target.z)
	var pitch: float = clampf(
		atan2(to_target.y, maxf(horiz, 0.001)),
		deg_to_rad(-MAX_PITCH_DEGREES),
		deg_to_rad(MAX_PITCH_DEGREES)
	)
	return Vector2(yaw, pitch)
