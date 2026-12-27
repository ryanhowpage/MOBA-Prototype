shader_type spatial;
// Event Horizon's ground patterns: rings that crowd toward the middle, a sheet
// of bent light, a clock face pulled long, a well, and the edge. Pattern
// numbers follow `grounds` in infall.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float well(float r, float t) {
	return line(abs(fract(log(r + 0.03) * 2.2 + 0.35 * t) - 0.5) - 0.5, 0.10) * smoothstep(0.06, 0.4, r);
}

float spokes(float r, float a, float t, float n) {
	float u = a / 6.2831853 * n;
	float pick = hash(vec2(mod(floor(u), n), 2.0));
	float go = fract(pick * 5.0 + 0.5 * t);
	float at = 1.0 - go;
	return line((fract(u) - 0.5) * r * 6.28 / n, 0.014) * smoothstep(at - 0.3 * go, at, r) * step(r, at) * smoothstep(0.0, 0.2, go);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return well(r, t) * (0.6 + 0.4 * sin(a + t));
	}
	if (pattern == 1) {
		return line(r - 0.80, 0.03) + spokes(r, a, t, 22.0);
	}
	if (pattern == 2) {
		// Twelve hours, each one pulled toward the middle.
		float h = abs(fract(a / 6.2831853 * 12.0) - 0.5);
		return line(h - 0.5, 0.05 + 0.05 * r) * smoothstep(0.30, 0.76, r) * step(r, 0.78) + line(r - 0.80, 0.02);
	}
	return well(r, t) * 0.8 + spokes(r, a, t, 26.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
