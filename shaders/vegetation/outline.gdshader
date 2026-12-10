shader_type spatial;
render_mode unshaded, cull_front;

// Contorno genérico para malhas estáticas (tronco, pedras): extrude pela normal
// e desenha só a parte de trás, criando a borda escura característica do estilo.
uniform float outline_width = 0.02;
uniform vec4 outline_color : source_color = vec4(0.05, 0.05, 0.05, 1.0);

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
