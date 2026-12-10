shader_type spatial;
render_mode unshaded, cull_front;

// Contorno escuro sincronizado com o balanço do vento das folhas,
// usando a mesma malha "casco invertido" (hull extrudida pela normal).
global uniform vec3 wind_direction;
global uniform float wind_strength;
global uniform float wind_speed;
global uniform float wind_scale;

uniform sampler2D wind_noise : filter_nearest, repeat_enable;
uniform float leaf_bend = 0.3;
uniform float outline_width = 0.035;
uniform vec4 outline_color : source_color = vec4(0.05, 0.08, 0.03, 1.0);

void vertex() {
	vec2 world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 noise_uv = world_xz * wind_scale + wind_direction.xz * TIME * wind_speed * 0.1;
	float n = textureLod(wind_noise, noise_uv, 0.0).r * 2.0 - 1.0;

	vec3 sway = vec3(wind_direction.x, 0.0, wind_direction.z) * n * wind_strength * leaf_bend;
	VERTEX += sway;
	VERTEX.y += sin(TIME * wind_speed * 2.0 + n * 3.0) * wind_strength * 0.1;

	// Extrude pela normal para desenhar o contorno (técnica do "casco invertido").
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
