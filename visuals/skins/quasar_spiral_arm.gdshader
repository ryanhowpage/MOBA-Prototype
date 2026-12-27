shader_type spatial;
// The galaxy behind the shoulders of Quasar's Spiral Arm skin
// (entities/models/skins/quasar_spiral_arm.gd): three arms of stars on a quad
// that its model turns. `power` follows the core in her chest.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform float power = 1.0;
// 1 is the whole galaxy; toward 0 its light is drawn into the center.
uniform float open : hint_range(0.0, 1.0) = 1.0;
// Toward 0 the stars go out one after another, from the rim to the core.
uniform float lit : hint_range(0.0, 1.0) = 1.0;

const vec3 DEEP = vec3(0.045, 0.085, 0.42);
const vec3 BLUE = vec3(0.16, 0.36, 1.0);
const vec3 ROSE = vec3(0.95, 0.42, 0.82);
const vec3 CREAM = vec3(1.0, 0.88, 0.66);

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

// Points of light, one or none to a cell.
float stars(vec2 p, float cells, float share) {
	vec2 q = p * cells;
	vec2 id = floor(q);
	float h = hash(id + cells);
	vec2 at = vec2(hash(id + 3.7), hash(id + 9.1)) * 0.6 + 0.2;
	float d = length(fract(q) - at);
	float share_in = step(1.0 - share, h);
	h = fract(h * 71.3);
	float shine = 0.65 + 0.35 * sin(TIME * (1.0 + 3.0 * h) + h * 40.0);
	return share_in * step(h, lit * 1.02) * smoothstep(0.22, 0.02, d) * shine;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	p /= max(open, 0.001);
	float r = length(p);
	float a = atan(p.y, p.x);
	float wisps = noise(p * 5.0) * 0.6 + noise(p * 12.0 + 7.0) * 0.4;
	// How far round from the nearest arm: 0 on its ridge, 1 between two.
	float turn = 3.0 * (a - log(max(r, 0.02) / 0.26) / 0.42) + (wisps - 0.5) * 1.5;
	float ridge = 0.5 + 0.5 * cos(turn);
	float behind = 0.5 + 0.5 * cos(turn + 0.95);
	float edge = smoothstep(1.0, 0.62, r + (wisps - 0.5) * 0.16);
	float inner = smoothstep(0.10, 0.34, r);
	float arm = pow(ridge, 5.0) * edge * mix(0.6, 1.0, inner);
	float core = pow(ridge, 34.0) * edge * inner;
	float blush = pow(behind, 7.0) * edge * inner;
	float haze = (0.30 + 0.70 * wisps) * smoothstep(0.98, 0.15, r);
	float bulge = exp(-r * r * 34.0);
	float glow = exp(-r * 5.5);

	float out_to = smoothstep(lit * 1.5, lit * 1.5 - 0.45, r + 0.3 * wisps) * step(0.001, lit);
	vec3 col = DEEP * haze * 0.9;
	col += BLUE * arm * (0.35 + 0.9 * wisps);
	col += ROSE * blush * (0.15 + 0.85 * wisps) * 0.8;
	col += vec3(0.62, 0.78, 1.0) * core * (0.25 + 0.95 * wisps);
	col += CREAM * (bulge * 1.9 + glow * 0.42);
	float field = stars(p, 26.0, 0.34) * 1.1 + stars(p + 0.31, 15.0, 0.22) * 1.6;
	col *= out_to;
	col += vec3(0.86, 0.92, 1.0) * field * smoothstep(0.99, 0.75, r) * (0.25 + 1.1 * arm + 0.6 * blush);
	float k = 0.75 + 0.25 * clamp(power, 0.0, 3.0);
	ALBEDO = col * k * 1.25;
	ALPHA = clamp(haze * 0.42 + arm * 0.45 + blush * 0.25 + bulge, 0.0, 0.92) * out_to * step(r, 1.0);
}
