shader_type spatial;
// Toon da Cuca: 3 faixas de luz da lua + luz da fogueira em degraus + rim azulado.
// Mesma matemática do shader da página de comparação (HTML).
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec3 base_color = vec3(0.149, 0.133, 0.169);
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform bool use_tex = false;
uniform float tex_gain = 1.0;
uniform bool flat_color = false;
uniform float rim_amt = 0.0;
uniform float fire_power = 1.5;
uniform vec3 moon_dir = vec3(-0.75, 0.8, 0.25);
uniform vec3 fire_pos = vec3(0.0, 1.0, 0.0);
uniform vec3 fire_color = vec3(1.0, 0.5, 0.12);

void fragment() {
	if (flat_color) {
		ALBEDO = base_color;
	} else {
		vec3 N = normalize(NORMAL);
		if (!FRONT_FACING) N = -N;
		vec3 M = normalize((VIEW_MATRIX * vec4(normalize(moon_dir), 0.0)).xyz);
		float d = dot(N, M);
		float s = d > 0.55 ? 1.28 : (d > 0.0 ? 1.0 : 0.68);
		vec3 L = (VIEW_MATRIX * vec4(fire_pos, 1.0)).xyz - VERTEX;
		float l = length(L);
		float f = dot(N, L / l) * fire_power / (1.0 + l * l * 0.16);
		vec3 o = base_color * s;
		o += fire_color * (f > 0.34 ? 0.5 : (f > 0.12 ? 0.22 : 0.0)) * (base_color * 0.8 + 0.25);
		o *= 0.78;
		float r = 1.0 - max(N.z, 0.0);
		if (rim_amt > 0.0 && r > 0.62 && d > -0.1) o = mix(o, vec3(0.42, 0.66, 0.72), rim_amt);
		if (use_tex) o *= texture(tex, UV).rgb * tex_gain;
		ALBEDO = o;
	}
}
