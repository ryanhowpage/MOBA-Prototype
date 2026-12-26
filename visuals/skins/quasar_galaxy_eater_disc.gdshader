shader_type spatial;
// The galaxy round Galaxy Eater's waist in its last form
// (entities/models/skins/quasar_galaxy_eater.gd): a flat disc of four arms,
// gold inside, rose and teal further out, with a dark hole in the middle where
// she stands. The bright stars on it are part of the mesh.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform float power = 1.0;
// 1 is the whole galaxy; toward 0 it winds up into its own middle.
uniform float open : hint_range(0.0, 1.0) = 1.0;

// Its colors from the middle out.
uniform vec3 inner = vec3(1.0, 0.74, 0.30);
uniform vec3 between = vec3(0.95, 0.30, 0.62);
uniform vec3 outer = vec3(0.16, 0.62, 0.74);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / max(open, 0.02);
	float r = length(p);
	float a = atan(p.y, p.x);
	float wisps = 0.6 * noise(p * 6.0) + 0.4 * noise(p * 14.0 + 5.0);
	float wind = a - log(max(r, 0.05) / 0.3) * 2.1 * (1.0 + 1.6 * (1.0 - open));
	float ridge = 0.5 + 0.5 * cos(4.0 * wind + (wisps - 0.5) * 1.3);
	float behind = 0.5 + 0.5 * cos(4.0 * wind + 1.1);
	float body = smoothstep(0.30, 0.42, r) * smoothstep(1.0, 0.66, r + (wisps - 0.5) * 0.12);
	float arm = pow(max(ridge, 0.0001), 3.2) * body;
	float veil = pow(max(behind, 0.0001), 5.0) * body;
	vec3 near = mix(inner, between, smoothstep(0.42, 0.72, r));
	vec3 col = mix(near, outer, smoothstep(0.70, 0.96, r)) * arm * (0.35 + 1.0 * wisps);
	col += outer * veil * 0.35 * wisps;
	col += inner * exp(-abs(r - 0.40) * 26.0) * body * 0.7;
	float haze = body * (0.10 + 0.20 * wisps);
	ALBEDO = col * power * 1.9;
	ALPHA = clamp(arm * 0.55 + haze + veil * 0.12, 0.0, 0.8) * power * step(r, 1.0);
}
