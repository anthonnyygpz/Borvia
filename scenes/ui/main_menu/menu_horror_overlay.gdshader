shader_type canvas_item;

uniform float grain_strength : hint_range(0.0, 0.25) = 0.065;
uniform float scanline_strength : hint_range(0.0, 0.3) = 0.08;
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.92;
uniform float left_scrim_strength : hint_range(0.0, 1.0) = 0.78;
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	float t = floor(TIME * 24.0);

	float left_scrim = smoothstep(0.68, 0.04, uv.x) * left_scrim_strength;

	vec2 centered = uv * 2.0 - 1.0;
	centered.x *= 1.15;
	float dist = length(centered);
	float vignette = smoothstep(0.45, 1.48, dist) * vignette_strength;

	float scanline = sin(uv.y * 540.0 + TIME * 1.5) * 0.5 + 0.5;
	float scan_dark = (1.0 - scanline) * scanline_strength;

	float grain = (hash12(uv * vec2(640.0, 360.0) + vec2(t * 17.3, t * 31.7)) - 0.5) * grain_strength;

	float glitch_band = step(0.92, hash12(vec2(floor(uv.y * 28.0), t))) * glitch_amount;
	float red_tint = glitch_band * 0.16;

	float alpha = clamp(left_scrim + vignette + scan_dark + glitch_band * 0.12, 0.0, 0.96);
	vec3 base_col = vec3(0.025, 0.018, 0.02) + vec3(red_tint, 0.0, 0.0) + vec3(grain);

	COLOR = vec4(clamp(base_col, 0.0, 1.0), alpha);
}
