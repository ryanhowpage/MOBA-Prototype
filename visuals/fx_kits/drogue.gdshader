shader_type spatial;
// Drogue's ground patterns: chute panels, a piton hole and a drop marker.
// Pattern numbers follow `grounds` in drogue.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float hub = line(r - 0.16, 0.05);
	if (pattern == 0) {
		return hub + line(length(p * vec2(1.0, 1.7)) - 0.62, 0.05);
	}
	if (pattern == 1) {
		return hub + step(0.22, r) * line(p.x, max(0.10 * (0.8 - r), 0.002)) * step(r, 0.78) + line(abs(p.x) - 0.3*p.y - 0.42, 0.05) * step(r, 0.7);
	}
	if (pattern == 2) {
		// A dish that lost its signal.
		return line(fract(r*4.0 - t*0.5) - 0.5, 0.22) * step(0.25, r) * step(0.35, hash(vec2(floor(a*5.0), floor(t*6.0))));
	}
	if (pattern == 3) {
		return line(r - 0.70, 0.04) + step(r, 0.70) * smoothstep(0.86, 0.98, abs(cos(4.0*a)));
	}
	// Four chevrons pointing in at the spot.
	vec2 q = abs(p.x) > abs(p.y) ? vec2(abs(p.x), p.y) : vec2(abs(p.y), p.x);
	return hub + line(q.x - 0.44 - abs(q.y), 0.07) * step(abs(q.y), 0.22) + line(q.x - 0.62 - abs(q.y), 0.06) * step(abs(q.y), 0.16);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
