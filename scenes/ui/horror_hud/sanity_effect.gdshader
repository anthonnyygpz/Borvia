shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float sanity_stress : hint_range(0.0, 1.0) = 0.0;
uniform float shock_impulse : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_phase = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	float intensity = clamp(sanity_stress + shock_impulse * 0.65, 0.0, 1.0);
	if (intensity <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 uv = SCREEN_UV;
		vec2 centered = uv - vec2(0.5);
		float dist = length(centered * vec2(1.15, 1.0));
		float edge_mask = smoothstep(0.28, 0.88, dist);

		float breath = sin(pulse_phase) * 0.5 + 0.5;
		float wave_amp = (intensity * intensity * 0.0022 + shock_impulse * 0.0045) * edge_mask;
		vec2 warp_offset = vec2(
			sin(uv.y * 7.0 + pulse_phase * 1.3) * wave_amp,
			cos(uv.x * 5.0 + pulse_phase * 0.9) * wave_amp * 0.6
		);
		vec2 sample_uv = clamp(
			uv + warp_offset - centered * (breath * intensity * intensity * 0.008),
			vec2(0.001),
			vec2(0.999)
		);

		float ca_strength = (intensity * 0.0038 + shock_impulse * 0.0065) * edge_mask;
		vec2 ca_dir = normalize(centered + vec2(0.0001)) * ca_strength;

		float r = texture(screen_texture, clamp(sample_uv + ca_dir, vec2(0.001), vec2(0.999))).r;
		float g = texture(screen_texture, sample_uv).g;
		float b = texture(screen_texture, clamp(sample_uv - ca_dir, vec2(0.001), vec2(0.999))).b;
		vec3 col = vec3(r, g, b);

		float blur_amt = max(intensity - 0.25, 0.0) * 0.0035 * edge_mask;
		if (blur_amt > 0.0002) {
			vec3 blur_col = (
				texture(screen_texture, clamp(sample_uv + vec2(blur_amt, blur_amt), vec2(0.001), vec2(0.999))).rgb +
				texture(screen_texture, clamp(sample_uv + vec2(-blur_amt, blur_amt), vec2(0.001), vec2(0.999))).rgb +
				texture(screen_texture, clamp(sample_uv + vec2(blur_amt, -blur_amt), vec2(0.001), vec2(0.999))).rgb +
				texture(screen_texture, clamp(sample_uv + vec2(-blur_amt, -blur_amt), vec2(0.001), vec2(0.999))).rgb
			) * 0.25;
			col = mix(col, blur_col, clamp(intensity * 0.55 * edge_mask, 0.0, 0.55));
		}

		float luma = dot(col, vec3(0.299, 0.587, 0.114));
		vec3 cold_gray = vec3(luma * 0.94, luma * 0.98, luma * 1.03);
		float desat_amt = clamp(intensity * 0.54 + shock_impulse * 0.22, 0.0, 0.72);
		col = mix(col, cold_gray, desat_amt);

		float t_frame = floor(TIME * 24.0);
		float grain = (hash12(uv * vec2(720.0, 405.0) + vec2(t_frame * 13.7, t_frame * 29.1)) - 0.5);
		col += vec3(grain * (intensity * 0.055 + shock_impulse * 0.04));

		float tunnel_level = clamp((intensity - 0.45) / 0.55, 0.0, 1.0);
		float corner_shadow = smoothstep(0.48, 1.02, dist) * tunnel_level * (0.28 + breath * 0.08);
		col *= (1.0 - corner_shadow);

		COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
	}
}
