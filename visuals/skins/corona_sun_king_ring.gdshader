shader_type spatial;
// Light falling round Sun Eater's waist: a thin flat ring of streaks (Corona's
// Black Hole form, entities/models/skins/corona_sun_king.gd). A plane, its
// middle the ring's.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.85, 0.36, 0.03, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.68, 0.22, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform float power = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Noise that joins up after `wrap` steps along x.
float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float turn = atan(p.y, p.x) / 6.2831853;
	float s = turn + 0.55 * r - TIME * 0.22;
	float n = 0.6 * noise(vec2(s * 11.0, r * 34.0), 11.0) + 0.4 * noise(vec2(s * 29.0 + 3.0, r * 60.0), 29.0);
	float body = smoothstep(0.76, 0.86, r) * smoothstep(0.98, 0.89, r);
	float line = exp(-abs(r - 0.865) * 90.0);
	float bead = pow(max(0.5 + 0.5 * cos(6.2831853 * (turn * 3.0 - TIME * 0.45)), 0.0001), 14.0);
	float a = clamp(body * smoothstep(0.35, 0.8, n) * 0.75 + line * (0.6 + 0.8 * bead), 0.0, 1.0);
	vec3 col = mix(deep.rgb, mid.rgb * 1.25, smoothstep(0.1, 0.7, a));
	col = mix(col, hot.rgb * 1.7, line * (0.3 + 0.7 * bead));
	ALBEDO = col * a * power;
	ALPHA = a * 0.85 * power;
}
