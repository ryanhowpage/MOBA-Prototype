shader_type spatial;
// Thin glass for a fish bowl or a soap bubble (sea.gd): clear in the middle and
// bright at its rim, with water standing in it up to `level` (in the mesh's own
// height, 0 to 1) when there is any.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 rim : source_color = vec4(0.85, 0.97, 1.0, 1.0);
uniform vec4 water : source_color = vec4(0.30, 0.80, 0.95, 1.0);
uniform float level = -1.0;
// How much the colors of a soap film show.
uniform float film = 0.0;
uniform float age = 0.0;
uniform float life = 1.5;

varying float high;
varying vec3 spot;

void vertex() {
	float grown = 1.0 - pow(1.0 - clamp(age / 0.28, 0.0, 1.0), 3.0);
	grown += 0.10 * sin(clamp(age / 0.4, 0.0, 1.0) * 3.14159);
	high = UV.y;
	spot = VERTEX;
	// Water keeps swinging a little after it is poured.
	float swing = film * 0.05 * sin(age * 13.0);
	VERTEX *= grown * vec3(1.0 + swing, 1.0 - swing, 1.0 + swing);
}

void fragment() {
	vec3 n = NORMAL;
	float face = clamp(abs(dot(n, VIEW)), 0.0, 1.0);
	float edge = pow(1.0 - face, 2.6);
	float gone = 1.0 - smoothstep(life - 0.3, life, age);
	vec3 col = rim.rgb;
	float a = 0.07 + 0.80 * edge;
	// The window that every glass ball reflects.
	vec2 q = n.xy - vec2(-0.42, 0.45);
	float shine = (1.0 - smoothstep(0.10, 0.17, abs(q.x))) * (1.0 - smoothstep(0.12, 0.20, abs(q.y))) * (FRONT_FACING ? 1.0 : 0.0);
	if (level > 0.0) {
		float top = level + 0.018 * sin(spot.x * 9.0 + age * 5.0) + 0.018 * sin(spot.z * 7.0 - age * 4.0);
		float wet = 1.0 - smoothstep(top - 0.01, top + 0.01, high);
		float line = 1.0 - smoothstep(0.0, 0.028, abs(high - top));
		col = mix(col, water.rgb, wet * 0.75);
		a = max(a, wet * 0.24 + 0.6 * edge * wet);
		col = mix(col, vec3(1.0), line);
		a = max(a, line * 0.8);
		float lip = smoothstep(0.965, 0.985, high);
		col = mix(col, vec3(1.0), lip);
		a = max(a, lip * 0.9);
	}
	vec3 soap = 0.5 + 0.5 * cos(6.2831 * (vec3(0.55, 0.72, 0.90) + edge * 0.9 + 0.25 * n.y + age * 0.3));
	col = mix(col, vec3(0.45, 0.80, 1.0) + soap * vec3(0.35, 0.15, 0.10), film * 0.8);
	a = clamp(a + shine * 0.75, 0.0, 0.95) * gone;
	col = mix(col, vec3(1.0), shine);
	ALBEDO = col * a;
	ALPHA = a;
}
