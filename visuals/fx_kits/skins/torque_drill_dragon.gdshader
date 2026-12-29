shader_type spatial;
// Drill Dragon's ground patterns: stone scales, and the thread of a drill.
// Pattern numbers follow `grounds` in visuals/fx_kits/torque.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Rows of pointed scales laid like roof tiles.
float scales(vec2 p) {
	float row = floor(p.y);
	vec2 q = vec2(fract(p.x + 0.5 * mod(row, 2.0)) - 0.5, fract(p.y));
	return line(abs(q.x) * 0.9 + q.y * 0.62 - 0.52, 0.09);
}

// A thread that winds in to the middle, `arms` starts.
float thread(float r, float a, float t, float arms, float pitch) {
	float s = fract(a / TAU * arms + r * pitch + t);
	return smoothstep(0.45, 0.62, s) * (1.0 - smoothstep(0.86, 1.0, s));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return scales(vec2(a / TAU * 14.0, r * 5.0)) * step(r, 0.74) * step(0.2, r);
	}
	if (pattern == 1) {
		return thread(r, a, -t * 0.4, 1.0, 4.0) * step(0.3, r) * step(r, 0.8);
	}
	if (pattern == 2) {
		return scales(vec2(a / TAU * 16.0 + t * 0.3, r * 5.0)) * step(0.4, r) * step(r, 0.78) + line(r - 0.34, 0.04);
	}
	if (pattern == 3) {
		// Two rows of teeth, closing.
		float saw = abs(fract(p.x * 4.5) - 0.5) * 2.0;
		return line(abs(p.y) - 0.10 - 0.26 * saw, 0.05) * step(abs(p.x), 0.56);
	}
	return thread(r, a, -t * 0.7, 3.0, 2.2) * step(0.16, r) * step(r, 0.8) + (1.0 - smoothstep(0.08, 0.14, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
