shader_type spatial;

// Shader simples de duas cores com iluminação em degraus (cel shading).
// Usado no tronco, nas pedras e no chão — a mistura entre as duas cores
// acontece pela normal (cima/baixo), dando o gradiente pintado da referência.
uniform vec4 color_top : source_color = vec4(0.8, 0.6, 0.3, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.4, 0.15, 0.1, 1.0);
uniform int light_steps = 3;

varying float v_height_mix;

void vertex() {
	v_height_mix = clamp(NORMAL.y * 0.5 + 0.5, 0.0, 1.0);
}

void fragment() {
	ALBEDO = mix(color_bottom.rgb, color_top.rgb, v_height_mix);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndotl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float steps = float(light_steps);
	float band = max(floor(ndotl * steps + 0.5) / steps, 0.35);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * band;
}
