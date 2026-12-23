shader_type spatial;
// Retrograde's ground patterns: clocks that run the wrong way.
// Pattern numbers follow `grounds` in retrograde.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float spokes(float r, float a, float n, float wide, float from, float to) {
	return step(abs(fract(a / 6.2831853 * n + 0.5) - 0.5), wide) * step(from, r) * step(r, to);
}

// A boot print at `c`, toes toward -Y.
float boot(vec2 p, vec2 c) {
	vec2 q = p - c;
	float sole = length((q + vec2(0.0, 0.08)) / vec2(0.11, 0.16));
	float heel = length((q - vec2(0.0, 0.16)) / vec2(0.08, 0.07));
	return 1.0 - smoothstep(0.85, 1.05, min(sole, heel));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// The ring and its hooked fins.
		float hook = fract((a + r * 2.2 + t) / 6.2831853 * 8.0);
		return line(r - 0.5, 0.07) + step(hook, 0.2) * step(0.55, r) * step(r, 0.74);
	}
	if (pattern == 1) {
		// Circles falling in on the old spot.
		return line(fract(r * 3.0 + t * 1.2) - 0.5, 0.13) * step(0.15, r) * step(r, 0.8);
	}
	if (pattern == 2) {
		// A dial cut in two, the halves slipped apart.
		vec2 q = p + vec2(0.0, 0.13 * sign(p.x));
		float d = length(q);
		return (line(d - 0.56, 0.05) + spokes(d, atan(q.y, q.x), 12.0, 0.09, 0.36, 0.5)) * step(0.05, abs(p.x)) + line(p.x, 0.035) * step(r, 0.82);
	}
	if (pattern == 3) {
		// Hours, and a swept wedge that runs backward.
		float back = fract((a + t * 2.0) / 6.2831853);
		return line(r - 0.72, 0.04) + spokes(r, a, 12.0, 0.1, 0.54, 0.7) + 0.5 * back * back * step(r, 0.5);
	}
	return boot(p, vec2(-0.2, 0.32)) + boot(p, vec2(0.2, -0.28)) + line(r - 0.74, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
