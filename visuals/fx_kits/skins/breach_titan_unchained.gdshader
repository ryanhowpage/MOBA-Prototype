shader_type spatial;
// Titan Unchained's ground patterns: chain links and cracked rock.
// Pattern numbers follow `grounds` in visuals/fx_kits/breach.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A round of chain: long links, every other one seen on edge.
float chain(float r, float a, float at, float n) {
	float k = a * n / TAU;
	vec2 q = vec2((fract(k) - 0.5) * TAU / n * at, r - at);
	float flat_ = mod(floor(k), 2.0);
	vec2 b = vec2(0.52 * TAU / n * at, 0.055);
	float oval = length(vec2(max(abs(q.x) - b.x + b.y, 0.0), q.y));
	return mix(line(oval - b.y, 0.022), line(oval, 0.03), flat_);
}

// Cracks that fork outward.
float cracks(vec2 p, float r, float a, float n) {
	float bend = 0.22 * sin(r * 11.0 + floor(a * n / TAU) * 2.3) + 0.10 * sin(r * 27.0);
	float k = abs(fract(a * n / TAU + bend * 0.5) - 0.5) * TAU / n * r;
	return line(k, 0.03 * (1.1 - r)) * smoothstep(0.10, 0.2, r) * step(r, 0.80);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return cracks(p, r, a, 5.0) + 0.7 * line(r - 0.2, 0.05);
	}
	if (pattern == 1) {
		return chain(r, a - t * 0.15, 0.60, 14.0) + 0.8 * cracks(p, r, a, 6.0);
	}
	if (pattern == 2) {
		float roll = fract(r * 3.0 - t * 0.9);
		return smoothstep(0.45, 0.85, roll) * step(roll, 0.92) * step(0.14, r) * step(r, 0.78) * (0.55 + 0.45 * step(0.12, abs(fract(a * 9.0 / TAU + floor(r * 3.0) * 0.4) - 0.5)))
			+ 0.8 * cracks(p, r, a, 7.0);
	}
	if (pattern == 3) {
		return chain(r, a + t * 0.2, 0.66, 16.0) + chain(r, a - t * 0.2, 0.40, 10.0);
	}
	return cracks(p, r, a, 9.0) + chain(r, a, 0.70, 18.0) + 0.7 * (1.0 - smoothstep(0.12, 0.3, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
