shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Touceiras de grama processuais (sem textura): a forma da lâmina vem de um
// "discard" no fragmento e o balanço usa os mesmos globais de vento das árvores.
global uniform vec3 wind_direction;
global uniform float wind_strength;
global uniform float wind_speed;
global uniform float wind_scale;

uniform vec4 grass_color : source_color = vec4(0.3, 0.68, 0.22, 1.0);
uniform float grass_bend = 0.6;
uniform float blade_height = 0.35;

varying float v_mask;

void vertex() {
	// Máscara 0 (base) a 1 (ponta) em espaço do objeto, antes da rotação/escala da instância.
	float mask = clamp(VERTEX.y / blade_height, 0.0, 1.0);
	v_mask = mask;

	vec2 world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec2 noise_uv = world_xz * wind_scale + wind_direction.xz * TIME * wind_speed * 0.1;
	float n = sin(noise_uv.x * 6.283) * cos(noise_uv.y * 6.283);

	vec3 sway = vec3(wind_direction.x, 0.0, wind_direction.z) * n * wind_strength * grass_bend * mask;
	VERTEX += sway;
}

void fragment() {
	// Afunila a lâmina perto da ponta.
	float width = mix(0.5, 0.06, v_mask);
	float d = abs(UV.x - 0.5);
	if (d > width) {
		discard;
	}
	ALBEDO = mix(grass_color.rgb * 0.75, grass_color.rgb * 1.25, v_mask);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
