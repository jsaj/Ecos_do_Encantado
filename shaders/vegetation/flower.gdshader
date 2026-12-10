shader_type spatial;
render_mode cull_disabled, unshaded, billboard;

// Florzinha processual (sem textura): um "blob" de 5 pétalas com centro amarelo,
// sempre de frente para a câmera (billboard), igual às manchas de flor da referência.
uniform vec4 petal_color : source_color = vec4(1.0, 0.85, 0.93, 1.0);
uniform vec4 center_color : source_color = vec4(1.0, 0.9, 0.35, 1.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float petals = 0.55 + 0.25 * cos(a * 5.0);
	if (r > petals) {
		discard;
	}
	float center_mask = smoothstep(0.25, 0.1, r);
	ALBEDO = mix(petal_color.rgb, center_color.rgb, center_mask);
}
