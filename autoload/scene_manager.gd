extends CanvasLayer

const TRANSITION_LAYER: int = 100
const TRANSITION_DURATION: float = 1.5
const IRIS_ANIM_NAME: StringName = &"iris"
const IRIS_SHADER_CODE: String = """
shader_type canvas_item;

uniform float circle_size : hint_range(-0.5, 1.5) = 1.5;
uniform float softness : hint_range(0.0, 1.0) = 0.8;

vec2 random(vec2 uv) {
	uv = vec2(dot(uv, vec2(127.1, 311.7)), dot(uv, vec2(269.5, 183.3)));
	return -1.0 + 2.0 * fract(sin(uv) * 43758.5453123);
}

float noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(dot(random(i + vec2(0.0, 0.0)), f - vec2(0.0, 0.0)),
			dot(random(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u.x),
		mix(dot(random(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
			dot(random(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 uv) {
	float f = 0.0;
	uv *= 5.0;
	mat2 m = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6));
	f = 0.5000 * noise(uv); uv = m * uv;
	f += 0.2500 * noise(uv); uv = m * uv;
	f += 0.1250 * noise(uv); uv = m * uv;
	f += 0.0625 * noise(uv);
	return f;
}

void fragment() {
	vec2 center = vec2(0.5, 0.5);
	vec2 uv = UV;
	uv.x = (uv.x - 0.5) * 1.777 + 0.5;
	float dist = distance(uv, center);
	float cloud = fbm(uv + TIME * 0.2) * 0.35;
	float alpha = smoothstep(circle_size - softness, circle_size + 0.1, dist - cloud);
	COLOR = vec4(0.0, 0.0, 0.0, alpha);
}
"""

var color_rect: ColorRect
var animation_player: AnimationPlayer
var material: ShaderMaterial
var is_input_locked: bool = false
var _is_transitioning: bool = false


func _ready() -> void:
	layer = TRANSITION_LAYER
	_setup_overlay()
	_setup_animation()


func _setup_overlay() -> void:
	color_rect = ColorRect.new()
	color_rect.name = "TransitionOverlay"
	color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(color_rect)

	material = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = IRIS_SHADER_CODE
	material.shader = shader
	color_rect.material = material
	color_rect.hide()


func _setup_animation() -> void:
	animation_player = AnimationPlayer.new()
	animation_player.name = "TransitionAnimationPlayer"
	add_child(animation_player)

	var library: AnimationLibrary = AnimationLibrary.new()
	var anim: Animation = Animation.new()
	var track_idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track_idx, NodePath(color_rect.name + ":material:shader_parameter/circle_size"))
	anim.track_insert_key(track_idx, 0.0, 2.0)
	anim.track_insert_key(track_idx, TRANSITION_DURATION, -0.5)
	anim.length = TRANSITION_DURATION
	library.add_animation(IRIS_ANIM_NAME, anim)
	animation_player.add_animation_library("", library)


func transition_to_scene(
	path: String,
	on_scene_loaded: Callable = Callable(),
	open_duration: float = TRANSITION_DURATION
) -> void:
	if _is_transitioning or path.is_empty():
		return
	_is_transitioning = true
	is_input_locked = true
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	color_rect.show()

	animation_player.speed_scale = 1.0
	animation_player.play(IRIS_ANIM_NAME)
	await animation_player.animation_finished

	get_tree().change_scene_to_file(path)
	if on_scene_loaded.is_valid():
		on_scene_loaded.call()

	animation_player.speed_scale = TRANSITION_DURATION / maxf(open_duration, 0.05)
	animation_player.play_backwards(IRIS_ANIM_NAME)
	await animation_player.animation_finished

	animation_player.speed_scale = 1.0
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	color_rect.hide()
	is_input_locked = false
	_is_transitioning = false
