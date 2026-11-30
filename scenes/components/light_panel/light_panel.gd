@tool
class_name LightPanel
extends Node3D

@export_group("Horror Lighting")
@export var light_color: Color = Color(0.76, 0.88, 0.82, 1.0):
	set(value):
		light_color = value
		_apply_static_lighting()

@export_range(0.0, 4.0, 0.05) var spot_base_energy: float = 1.15:
	set(value):
		spot_base_energy = maxf(value, 0.0)
		_apply_static_lighting()

@export_range(0.0, 2.0, 0.02) var omni_base_energy: float = 0.52:
	set(value):
		omni_base_energy = maxf(value, 0.0)
		_apply_static_lighting()

@export_group("Fluorescent Flicker")
@export var enable_horror_flicker: bool = true
@export_range(1.0, 20.0, 0.5) var min_flicker_interval: float = 3.0
@export_range(2.0, 30.0, 0.5) var max_flicker_interval: float = 10.5
@export_range(0.0, 0.25, 0.005) var subtle_pulse_strength: float = 0.035

@onready var omni_light: OmniLight3D = get_node_or_null("OmniLight3D")
@onready var spot_light: SpotLight3D = get_node_or_null("SpotLight3D")
@onready var panel_mesh: MeshInstance3D = get_node_or_null("MeshInstance3D")
@onready var audio_flicker: AudioStreamPlayer3D = get_node_or_null("AudioFlicker")

var _panel_material: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _flicker_timer: float = 4.0
var _burst_steps_left: int = 0
var _burst_step_timer: float = 0.0
var _current_multiplier: float = 1.0
var _time_accum: float = 0.0
var _phase_offset: float = 0.0
var _forced_off: bool = false


func set_forced_off(off: bool, play_sound: bool = true) -> void:
	if _forced_off == off:
		return
	_forced_off = off
	if _forced_off:
		if play_sound and audio_flicker and audio_flicker.stream:
			audio_flicker.pitch_scale = _rng.randf_range(0.75, 0.9)
			audio_flicker.play()
		_apply_multiplier(0.0)
	else:
		_apply_multiplier(1.0)
		if play_sound:
			_start_flicker_burst()


func _ready() -> void:
	_ensure_panel_material()
	_apply_static_lighting()
	if Engine.is_editor_hint():
		return
	_setup_runtime_flicker()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not enable_horror_flicker:
		return
	if _forced_off or _is_externally_blacked_out():
		_apply_multiplier(0.0)
		return

	_time_accum += delta
	if _burst_steps_left > 0:
		_burst_step_timer -= delta
		if _burst_step_timer <= 0.0:
			_advance_flicker_burst()
		return

	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_start_flicker_burst()
		return

	var wave: float = sin(_time_accum * 7.5 + _phase_offset) * 0.5 + sin(_time_accum * 19.0 + _phase_offset * 1.7) * 0.5
	var mult: float = 1.0 - subtle_pulse_strength * (0.5 + 0.5 * wave)
	_apply_multiplier(mult)


func _ensure_panel_material() -> void:
	var mesh_node: MeshInstance3D = get_node_or_null("MeshInstance3D") as MeshInstance3D
	if mesh_node == null:
		return
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _panel_material == null:
		_panel_material = StandardMaterial3D.new()
		_panel_material.roughness = 0.95
		_panel_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_panel_material.emission_enabled = true
	_panel_material.albedo_color = light_color.lightened(0.35)
	_panel_material.emission = light_color
	_panel_material.emission_energy_multiplier = 0.75
	mesh_node.material_override = _panel_material


func _apply_static_lighting() -> void:
	if not is_inside_tree():
		return
	_ensure_panel_material()
	var omni: OmniLight3D = get_node_or_null("OmniLight3D") as OmniLight3D
	if omni != null:
		omni.visible = false
		omni.light_energy = 0.0
	var spot: SpotLight3D = get_node_or_null("SpotLight3D") as SpotLight3D
	if spot != null:
		spot.light_color = light_color
		spot.light_energy = _effective_spot_energy()


func _setup_runtime_flicker() -> void:
	var pos_hash: int = (
		int(round(global_position.x * 100.0)) * 73856093
		^ int(round(global_position.y * 100.0)) * 19349663
		^ int(round(global_position.z * 100.0)) * 83492791
	)
	_rng.seed = abs(pos_hash) + 1337
	_phase_offset = _rng.randf_range(0.0, TAU)
	_flicker_timer = _rng.randf_range(min_flicker_interval, max_flicker_interval)
	_set_panel_visual_intensity(1.0)


func _start_flicker_burst() -> void:
	_burst_steps_left = _rng.randi_range(2, 6)
	if audio_flicker and audio_flicker.stream and not audio_flicker.playing:
		audio_flicker.pitch_scale = _rng.randf_range(0.92, 1.08)
		audio_flicker.play()
	_advance_flicker_burst()


func _advance_flicker_burst() -> void:
	_burst_steps_left -= 1
	if _burst_steps_left <= 0:
		_apply_multiplier(1.0)
		_flicker_timer = _rng.randf_range(min_flicker_interval, max_flicker_interval)
		return

	var is_dip: bool = (_burst_steps_left % 2) == 1
	var target_mult: float = _rng.randf_range(0.06, 0.42) if is_dip else _rng.randf_range(0.75, 1.05)
	_burst_step_timer = _rng.randf_range(0.03, 0.09)
	_apply_multiplier(target_mult)


func _effective_spot_energy() -> float:
	return spot_base_energy + omni_base_energy * 0.65


func _apply_multiplier(mult: float) -> void:
	_current_multiplier = mult
	if omni_light != null:
		omni_light.visible = false
		omni_light.light_energy = 0.0
	if spot_light != null:
		spot_light.light_energy = _effective_spot_energy() * mult
	_set_panel_visual_intensity(mult)


func _set_panel_visual_intensity(mult: float) -> void:
	if _panel_material == null:
		return
	_panel_material.emission_energy_multiplier = clampf(mult * 0.75, 0.01, 1.5)
	_panel_material.albedo_color = light_color.lightened(0.35).darkened(clampf((1.0 - mult) * 0.85, 0.0, 0.85))


func _is_externally_blacked_out() -> bool:
	var parent_level: Node = get_tree().current_scene if get_tree() != null else null
	if parent_level != null and "is_blackout" in parent_level:
		return bool(parent_level.get("is_blackout"))
	return false
