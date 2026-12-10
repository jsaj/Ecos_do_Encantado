shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Globals definidos em Projeto > Configurações > Shader Globals (ver project.godot).
global uniform vec3 wind_direction;
global uniform float wind_strength;
global uniform float wind_speed;
global uniform float wind_scale;

uniform vec4 leaf_color : source_color = vec4(0.35, 0.62, 0.18, 1.0);
uniform sampler2D wind_noise : filter_nearest, repeat_enable;
uniform float leaf_bend = 0.3;
uniform int light_steps = 3;

void vertex() {
	// Posição no mundo para que o ruído "passe" pela cena e não por cada malha.
	vec2 world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 noise_uv = world_xz * wind_scale + wind_direction.xz * TIME * wind_speed * 0.1;
	float n = textureLod(wind_noise, noise_uv, 0.0).r * 2.0 - 1.0;

	// Deslocamento lateral na direção do vento (assume que o nó da árvore não está rotacionado).
	vec3 sway = vec3(wind_direction.x, 0.0, wind_direction.z) * n * wind_strength * leaf_bend;
	VERTEX += sway;

	// Pequena oscilação vertical para dar vida às folhas.
	VERTEX.y += sin(TIME * wind_speed * 2.0 + n * 3.0) * wind_strength * 0.1;
}

void fragment() {
	ALBEDO = leaf_color.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	// Iluminação em degraus (cel shading) para o visual de pixel art saturado.
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float steps = float(light_steps);
	float band = max(floor(ndotl * steps + 0.5) / steps, 0.4);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * band;
}
