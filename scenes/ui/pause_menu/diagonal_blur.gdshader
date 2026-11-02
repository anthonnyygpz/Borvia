shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float blur_amount : hint_range(0.0, 5.0) = 3.5;
uniform float split_position : hint_range(0.0, 1.0) = 0.42;
uniform float diagonal_slope : hint_range(-1.0, 1.0) = -0.22;
uniform vec4 side_color : source_color = vec4(0.03, 0.03, 0.04, 0.98);
uniform vec4 border_color : source_color = vec4(0.85, 0.15, 0.15, 0.9);
uniform float border_width : hint_range(0.0, 0.02) = 0.003;
uniform vec4 blur_tint : source_color = vec4(0.02, 0.02, 0.04, 0.35);

void fragment() {
	float diagonal_x = split_position + (UV.y - 0.5) * diagonal_slope;
	float dist = UV.x - diagonal_x;
	
	vec4 blurred = textureLod(screen_texture, SCREEN_UV, blur_amount);
	vec4 game_blurred = vec4(mix(blurred.rgb, blur_tint.rgb, blur_tint.a), 1.0);
	
	if (dist < 0.0) {
		COLOR = side_color;
	} else if (dist < border_width) {
		float t = dist / max(border_width, 0.0001);
		COLOR = mix(border_color, game_blurred, t * 0.3);
	} else {
		COLOR = game_blurred;
	}
}
