class_name PowerLever
extends StaticBody3D

signal power_restored(player: Node3D)
signal power_cut

@export var is_power_on: bool = true
@export var allow_toggle: bool = false
@export var lights_container: Node3D
@export var controlled_lights: Array[LightPanel] = []
@export var lever_up_angle: float = -38.0
@export var lever_down_angle: float = 38.0

@onready var lever_pivot: Node3D = $LeverPivot
@onready var status_led: MeshInstance3D = $StatusLed
@onready var status_label: Label3D = $StatusLabel
@onready var led_light: OmniLight3D = $LedLight
@onready var audio_player: AudioStreamPlayer3D = $AudioPlayer
@onready var interactable: Interactable = $PowerLeverInteractable

var _pulse_tween: Tween
var _led_material: StandardMaterial3D


func _ready() -> void:
	_setup_materials()
	if interactable:
		interactable.show_world_prompt = false
	_apply_visual_state(false)
	call_deferred("_sync_controlled_lights", false)


func toggle_power(player: Node3D = null) -> void:
	if is_power_on:
		trip_power()
	else:
		restore_power(player)


func _setup_materials() -> void:
	if status_led and status_led.material_override is StandardMaterial3D:
		_led_material = (status_led.material_override as StandardMaterial3D).duplicate()
		status_led.material_override = _led_material
	elif status_led:
		_led_material = StandardMaterial3D.new()
		status_led.material_override = _led_material


func trip_power() -> void:
	if not is_power_on:
		return
	is_power_on = false
	_apply_visual_state(true)
	_play_audio(0.85)
	power_cut.emit()


func restore_power(player: Node3D = null) -> void:
	if is_power_on:
		return
	is_power_on = true
	_apply_visual_state(true)
	_play_audio(1.2)
	power_restored.emit(player)


func _apply_visual_state(animate: bool) -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()

	var target_rot_x: float = deg_to_rad(lever_up_angle if is_power_on else lever_down_angle)
	if lever_pivot:
		if animate:
			var tween: Tween = create_tween()
			tween.tween_property(lever_pivot, "rotation:x", target_rot_x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			lever_pivot.rotation.x = target_rot_x

	var led_color: Color = Color(0.15, 0.95, 0.25) if is_power_on else Color(1.0, 0.12, 0.12)
	var led_energy: float = 1.2 if is_power_on else 2.5

	if _led_material:
		_led_material.albedo_color = led_color
		_led_material.emission_enabled = true
		_led_material.emission = led_color
		_led_material.emission_energy_multiplier = led_energy

	if led_light:
		led_light.light_color = led_color
		led_light.light_energy = 0.3 if is_power_on else 0.8

	if status_label:
		status_label.text = "ACTIVO" if is_power_on else "APAGADO"
		status_label.modulate = Color(0.35, 0.9, 0.42) if is_power_on else Color(0.95, 0.3, 0.28)

	if interactable:
		if allow_toggle:
			interactable.prompt_message = "Apagar luces de la tienda" if is_power_on else "Encender luces de la tienda"
		else:
			interactable.prompt_message = "Jalar palanca para encender la luz" if not is_power_on else ""

	_sync_controlled_lights(animate)

	if not is_power_on and led_light:
		_start_pulse_animation()


func _collect_target_lights() -> Array[LightPanel]:
	var panels: Array[LightPanel] = []
	for panel: LightPanel in controlled_lights:
		if is_instance_valid(panel) and not panels.has(panel):
			panels.append(panel)
	if is_instance_valid(lights_container):
		for child: Node in lights_container.get_children():
			if child is LightPanel:
				var lp: LightPanel = child as LightPanel
				if not panels.has(lp):
					panels.append(lp)
	return panels


func _sync_controlled_lights(play_effects: bool = true) -> void:
	var panels: Array[LightPanel] = _collect_target_lights()
	if not play_effects or not is_power_on:
		for panel: LightPanel in panels:
			panel.set_forced_off(not is_power_on, play_effects)
		return

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i: int in range(panels.size()):
		var panel: LightPanel = panels[i]
		var delay: float = 0.04 * float(i) + rng.randf_range(0.0, 0.08)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_instance_valid(panel) and is_power_on:
				panel.set_forced_off(false, true)
		)


func _start_pulse_animation() -> void:
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(led_light, "light_energy", 1.4, 0.6).set_trans(Tween.TRANS_SINE)
	_pulse_tween.tween_property(led_light, "light_energy", 0.3, 0.6).set_trans(Tween.TRANS_SINE)


func _play_audio(pitch: float) -> void:
	if audio_player and audio_player.stream:
		audio_player.pitch_scale = pitch
		audio_player.play()


func get_grip_world_position() -> Vector3:
	var grip: Node3D = get_node_or_null("LeverPivot/LeverGrip") as Node3D
	if grip:
		return grip.global_position
	if lever_pivot:
		return lever_pivot.global_position
	return global_position


func get_post_activation_look_target() -> Dictionary:
	var scene_root: Node = get_tree().current_scene
	if scene_root:
		var note: RulesNote = _find_linked_rules_note(scene_root)
		if note and not note.has_fallen():
			var land_pos: Vector3 = note.global_position + note.fall_offset
			return {"valid": true, "position": land_pos}

	var panels: Array[LightPanel] = _collect_target_lights()
	var closest_panel: LightPanel = null
	var closest_dist_sq: float = INF
	for panel: LightPanel in panels:
		if not is_instance_valid(panel):
			continue
		var d_sq: float = global_position.distance_squared_to(panel.global_position)
		if d_sq < closest_dist_sq:
			closest_dist_sq = d_sq
			closest_panel = panel
	if closest_panel:
		return {"valid": true, "position": closest_panel.global_position}
	return {"valid": false, "position": Vector3.ZERO}


func _find_linked_rules_note(node: Node) -> RulesNote:
	if node is RulesNote:
		var note: RulesNote = node as RulesNote
		if note.power_lever == self:
			return note
	for child: Node in node.get_children():
		var found: RulesNote = _find_linked_rules_note(child)
		if found:
			return found
	return null
