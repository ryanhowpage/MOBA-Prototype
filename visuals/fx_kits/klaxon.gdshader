shader_type spatial;
// Klaxon's ground patterns: horn waves, beacon sweeps and siren bars.
// Pattern numbers follow `grounds` in klaxon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return line(r - 0.45, 0.07) * smoothstep(0.1, 0.5, cos(3.0*a + t));
	}
	if (pattern == 1) {
		return line(fract(4.0*r - 2.0*t) - 0.5, 0.18) * smoothstep(0.35, 0.8, cos(a));
	}
	if (pattern == 2) {
		// A lamp turning.
		return smoothstep(0.75, 1.0, abs(cos(a - 3.0*t))) * smoothstep(0.1, 0.3, r) * step(r, 0.8) * 0.7 + line(r - 0.8, 0.04);
	}
	if (pattern == 3) {
		return line(abs(fract(3.0*p.x + 0.0) - 0.5) - 0.25, 0.12) * step(r, 0.6) + line(r - 0.64, 0.05);
	}
	float beam = smoothstep(0.80, 1.0, cos(4.0*a - 5.0*t)) * smoothstep(0.15, 0.4, r) * step(r, 0.86);
	return 0.6*beam + line(fract(3.0*r + 1.2*t) - 0.5, 0.07) * step(r, 0.88) * smoothstep(0.1, 0.3, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
