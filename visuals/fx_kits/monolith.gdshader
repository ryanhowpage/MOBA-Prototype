shader_type spatial;
// Monolith's ground patterns: the grid of space bent down toward a mass.
// Pattern numbers follow `grounds` in monolith.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Rings that crowd together toward the middle, sliding in.
float sink(float r, float n, float t) {
	return line(abs(fract(n*log2(r + 0.04) + t) - 0.5) - 0.0, 0.16);
}

// Spokes that wind as they go in.
float wind(float r, float a, float n, float twist, float w) {
	float s = fract((a + twist*log2(r + 0.05)) / 6.2831853 * n) - 0.5;
	return line(s * r * 6.2831853 / n, w);
}

float motif(vec2 p, float r, float a, float t) {
	float inside = smoothstep(0.1, 0.2, r) * step(r, 0.84);
	if (pattern == 0) {
		return sink(r, 1.5, 0.0) * inside;
	}
	if (pattern == 1) {
		return max(sink(r, 1.6, t*0.9), 0.8*wind(r, a, 12.0, 0.0, 0.03)) * inside;
	}
	if (pattern == 2) {
		float side = cos(mod(a, PI/3.0) - PI/6.0) * r;
		return line(side - 0.62, 0.05) + line(side - 0.44, 0.03);
	}
	if (pattern == 3) {
		return wind(r, a, 5.0, 0.9, 0.05) * inside;
	}
	if (pattern == 4) {
		float grid = max(sink(r, 1.7, t*0.6), wind(r, a - t*0.3, 14.0, 0.5, 0.022));
		return grid * inside * (0.55 + 0.45*(1.0 - r));
	}
	return max(0.8*sink(r, 1.2, t*0.25), 0.5*wind(r, a, 18.0, 0.35, 0.018)) * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
