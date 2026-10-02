extends CanvasLayer

var color_rect: ColorRect
var animation_player: AnimationPlayer
var material: ShaderMaterial

func _ready() -> void:
	layer = 100
	
	color_rect = ColorRect.new()
	color_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(color_rect)
	
	material = ShaderMaterial.new()
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float circle_size : hint_range(-0.5, 1.5) = 1.5;
uniform float softness : hint_range(0.0, 1.0) = 0.8;

vec2 random(vec2 uv){
    uv = vec2( dot(uv, vec2(127.1,311.7) ),
               dot(uv, vec2(269.5,183.3) ) );
    return -1.0 + 2.0 * fract(sin(uv) * 43758.5453123);
}

float noise(vec2 uv) {
    vec2 i = floor(uv);
    vec2 f = fract(uv);
    vec2 u = f*f*(3.0-2.0*f);
    return mix( mix( dot( random(i + vec2(0.0,0.0) ), f - vec2(0.0,0.0) ),
                     dot( random(i + vec2(1.0,0.0) ), f - vec2(1.0,0.0) ), u.x),
                mix( dot( random(i + vec2(0.0,1.0) ), f - vec2(0.0,1.0) ),
                     dot( random(i + vec2(1.0,1.0) ), f - vec2(1.0,1.0) ), u.x), u.y);
}

float fbm(vec2 uv) {
    float f = 0.0;
    uv *= 5.0; // Escala del gas
    mat2 m = mat2(vec2(1.6,  1.2), vec2(-1.2,  1.6));
    f  = 0.5000*noise(uv); uv = m*uv;
    f += 0.2500*noise(uv); uv = m*uv;
    f += 0.1250*noise(uv); uv = m*uv;
    f += 0.0625*noise(uv);
    return f;
}

void fragment() {
	vec2 center = vec2(0.5, 0.5);
	vec2 uv = UV;
	
	// Mantener proporción aprox 16:9
	uv.x = (uv.x - 0.5) * 1.777 + 0.5;
	
	float dist = distance(uv, center);
	
	// Agregamos ruido fbm animado por tiempo para darle textura gaseosa/ahumada
	float cloud = fbm(uv + TIME * 0.2) * 0.35;
	float noisy_dist = dist - cloud;
	
	// Un smoothstep ultra suave para que los bordes parezcan niebla
	float alpha = smoothstep(circle_size - softness, circle_size + 0.1, noisy_dist);
	
	COLOR = vec4(0.0, 0.0, 0.0, alpha);
}
"""
	material.shader = shader
	color_rect.material = material
	
	animation_player = AnimationPlayer.new()
	add_child(animation_player)
	
	var library = AnimationLibrary.new()
	var anim = Animation.new()
	var track_idx = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track_idx, NodePath(color_rect.name + ":material:shader_parameter/circle_size"))
	anim.track_insert_key(track_idx, 0.0, 2.0)
	# Transición mucho más lenta y dramática (1.5 segundos en lugar de 0.6)
	anim.track_insert_key(track_idx, 1.5, -0.5) 
	anim.length = 1.5
	library.add_animation("iris", anim)
	animation_player.add_animation_library("", library)
	
	# Ocultamos el rectángulo para garantizar que no queden bordes sucios al jugar
	color_rect.hide()


func transition_to_scene(path: String) -> void:
	# Bloquear el ratón para que no toquen otros botones mientras hay transición
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	
	# Hacemos visible la capa de humo
	color_rect.show()
	
	# Reproducir animación de cierre de iris
	animation_player.play("iris")
	await animation_player.animation_finished
	
	# Cambiar de escena
	get_tree().change_scene_to_file(path)
	
	# Reproducir animación de apertura de iris (al revés)
	animation_player.play_backwards("iris")
	await animation_player.animation_finished
	
	# Desbloquear el ratón y ocultar el humo por completo
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	color_rect.hide()
