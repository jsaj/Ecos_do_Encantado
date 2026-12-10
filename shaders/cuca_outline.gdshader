shader_type spatial;
// Contorno de xilogravura: casco invertido empurrado ao longo da normal, no espaço da câmera.
render_mode unshaded, cull_front;
uniform float width = 0.014;
uniform vec3 ink = vec3(0.039, 0.027, 0.039);
void vertex() {
	vec4 m = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	m.xyz += normalize(MODELVIEW_NORMAL_MATRIX * NORMAL) * width;
	POSITION = PROJECTION_MATRIX * m;
}
void fragment() { ALBEDO = ink; }
