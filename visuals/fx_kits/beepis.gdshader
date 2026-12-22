shader_type spatial;
// Beepis's ground patterns: rails and rungs, the courier's own track.
// Pattern numbers follow `grounds` in beepis.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float rails = line(abs(p.x) - 0.26, 0.045) * step(abs(p.y), 0.72);
	float rungs = line(fract(p.y*3.2 - t*0.8) - 0.5, 0.13) * step(abs(p.x), 0.26) * step(abs(p.y), 0.72);
	if (pattern == 0) {
		return rails + 0.6*rungs;
	}
	if (pattern == 1) {
		vec2 q = vec2(abs(p.x) - 0.3, p.y);
		return line(length(q) - 0.2, 0.05) + line(length(q) - 0.09, 0.04);
	}
	if (pattern == 2) {
		float coil = line(r - 0.5 - 0.09*sin(14.0*a + t*3.0), 0.05);
		return coil + line(r - 0.26, 0.05);
	}
	if (pattern == 3) {
		vec2 q = abs(p);
		float corner = line(max(q.x, q.y) - 0.55, 0.05) * step(0.32, min(q.x, q.y));
		return corner + rails*step(r, 0.42) + line(r - 0.12, 0.05);
	}
	// Three beeps in a row.
	float beeps = line(length(p - vec2(-0.36, 0.0)) - 0.13, 0.05) + line(length(p) - 0.13, 0.05) + line(length(p - vec2(0.36, 0.0)) - 0.13, 0.05);
	return pattern == 4 ? beeps : beeps*step(0.0, p.x) + line(p.y, 0.05)*step(p.x, 0.0)*step(-0.65, p.x);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
