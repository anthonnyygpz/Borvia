shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.92, 0.92, 0.90);
uniform vec3 border_color : source_color = vec3(0.0, 0.0, 0.0); // <-- Nuevo control para la línea
uniform float grid_size = 2.0;
uniform float border_width = 0.05;
uniform float bump_strength = 2.0;

uniform sampler2D noise_texture : repeat_enable;

void fragment() {
    vec2 cell_uv = fract(UV * grid_size);
    vec2 dist_to_center = abs(cell_uv - vec2(0.5));
    float max_dist = max(dist_to_center.x, dist_to_center.y);

    float center_mask = 1.0 - smoothstep(0.5 - border_width - 0.02, 0.5 - border_width, max_dist);
    float pores = texture(noise_texture, UV * grid_size).r;
    float surface_height = center_mask - (pores * center_mask * 0.5);

    // Usa el negro en las orillas (donde la máscara es 0) y el color base en el centro
    vec3 final_base_color = mix(border_color, base_color, center_mask);

    // Aplica los poros oscureciendo solo el centro
    ALBEDO = final_base_color * (1.0 - (pores * center_mask * 0.3));
    
    ROUGHNESS = 0.9 - (pores * center_mask * 0.2);

    vec2 d = vec2(dFdx(surface_height), dFdy(surface_height)) * bump_strength;
    NORMAL_MAP = normalize(vec3(-d.x, -d.y, 1.0)) * 0.5 + 0.5;
}