shader_type spatial;
// Smoke And Mirrors' ground patterns: smoke under the lights, and a fan of cards.
// Pattern numbers follow `grounds` in zerus.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` copies of the space round the middle, each with +Y outward.
vec2 petal(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float smoke(vec2 p, float r, float turn, float size) {
	float k = turn + r * 1.8;
	vec2 q = vec2(cos(k) * p.x - sin(k) * p.y, sin(k) * p.x + cos(k) * p.y) * size;
	return noise(q) * 0.65 + noise(q * 2.3 + 4.0) * 0.35;
}

// A card `tall` high round the middle of `p`, with its diamond.
float card(vec2 p, float tall) {
	p /= tall;
	vec2 q = abs(p) - vec2(0.30, 0.47);
	float box = max(q.x, q.y);
	float pip = 1.0 - smoothstep(0.16, 0.20, abs(p.x) * 1.5 + abs(p.y));
	return line(box, 0.05) + pip + 0.18 * step(box, 0.0);
}

float fan(float r, float a, float t, float n, float far, float tall) {
	return card(petal(r, a - t * 0.25, n) - vec2(0.0, far), tall);
}

float motif(vec2 p, float r, float a, float t) {
	float haze = smoothstep(0.42, 0.85, smoke(p, r, t * 0.45, 3.6));
	if (pattern == 0) {
		return haze * (1.0 - r);
	}
	if (pattern == 1) {
		return haze * 0.7 * (1.0 - 0.4 * smoothstep(0.6, 0.85, r)) + 0.55 * fan(r, a, t, 6.0, 0.56, 0.30);
	}
	if (pattern == 2) {
		// Only the band hits, so only the band is filled (radius 1 is its outer edge).
		float band = smoothstep(0.69, 0.71, r);
		return band * (0.45 * haze + 0.9 * fan(r, a, t, 14.0, 0.85, 0.22));
	}
	if (pattern == 3) {
		return haze * 0.5 + line(fract(r * 3.0 + t * 0.6) - 0.5, 0.08) * 0.6;
	}
	if (pattern == 7) {
		return fan(r, a, t, 8.0, 0.50, 0.36) + line(r - 0.24, 0.02);
	}
	return fan(r, a, t, 5.0, 0.42, 0.42);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
