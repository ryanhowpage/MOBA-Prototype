shader_type spatial;
// World Anchor's ground patterns: rings of chain, an anchor, and stars.
// Pattern numbers follow `grounds` in hawser.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A ring of chain links at `at` with `n` pairs of them.
float chain(float r, float a, float at, float n, float t) {
	float u = a / 6.2831853 * n + t;
	float k = fract(u) - 0.5;
	float flat_ = mod(floor(u), 2.0);
	vec2 q = vec2(k * 6.2831853 * at / n, r - at);
	float open = abs(length(q * vec2(0.72, 1.25)) - 0.055);
	return mix(line(open, 0.028), line(q.y, 0.03) * step(abs(k), 0.42), flat_);
}

// A four-pointed star `s` big at `c`.
float star(vec2 p, vec2 c, float s) {
	vec2 q = abs(p - c) / s;
	return smoothstep(0.04, 0.0, sqrt(q.x + 0.0001) + sqrt(q.y + 0.0001) - 1.0);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return chain(r, a, 0.64, 18.0, t * 0.5) + star(p, vec2(0.0), 0.40);
	}
	if (pattern == 1) {
		return chain(r, a, 0.60, 16.0, -t * 0.6) + line(r - 0.24, 0.05);
	}
	if (pattern == 2) {
		float shank = line(p.x, 0.07) * step(abs(p.y - 0.03), 0.42);
		float stock = line(p.y + 0.20, 0.06) * step(abs(p.x), 0.26);
		float arms = line(r - 0.45, 0.07) * smoothstep(0.02, 0.16, p.y);
		float eye = line(length(p + vec2(0.0, 0.46)) - 0.09, 0.045);
		return max(max(shank, stock), max(arms, eye)) + chain(r, a, 0.68, 20.0, t * 0.3);
	}
	float sky = star(p, vec2(0.0), 0.34);
	for (int i = 0; i < 5; i++) {
		float b = float(i) * 1.2566371 + 0.4 - t * 0.3;
		sky += 0.8 * star(p, vec2(cos(b), sin(b)) * 0.42, 0.15);
	}
	return sky + chain(r, a, 0.68, 20.0, t * (pattern == 3 ? 1.6 : 0.3));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
