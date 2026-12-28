shader_type spatial;
// Coupler's ground patterns: rails, buffers and chain, stamped like the plates
// on a freight wagon. Pattern numbers follow `grounds` in coupler.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The outline of a box `b` half as wide and long, at the middle.
float box(vec2 p, vec2 b, float w) {
	vec2 d = abs(p) - b;
	return line(max(d.x, d.y), w);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Hitch Chain: an open coupling jaw.
		return line(r - 0.46, 0.07)*step(0.62, abs(a)) + box(p + vec2(0.0, 0.0), vec2(0.13, 0.2), 0.05);
	}
	if (pattern == 1) {
		// Buffer: four round stops on their rods.
		vec2 q = abs(p) - vec2(0.44);
		return line(length(q) - 0.2, 0.05) + line(length(q) - 0.08, 0.04) + line(abs(p.x) - abs(p.y), 0.05)*step(r, 0.4);
	}
	if (pattern == 2) {
		// Drawbar: a bar with an eye at each end.
		float eye = length(vec2(p.x, abs(p.y) - 0.52)) - 0.15;
		return line(eye, 0.055) + box(p, vec2(0.09, 0.36), 0.05);
	}
	if (pattern == 3) {
		// Runaway Train: two rails over their sleepers.
		float tie = line(fract(p.y*3.2 - t*0.9) - 0.5, 0.17)*step(abs(p.x), 0.56);
		return line(abs(p.x) - 0.34, 0.06)*step(abs(p.y), 0.76) + 0.5*tie*step(abs(p.y), 0.7);
	}
	// Slack: three links in a row.
	float y = mod(p.y + 0.24, 0.48) - 0.24;
	return line(length(vec2(p.x*1.5, y)) - 0.27, 0.07)*step(abs(p.y), 0.72);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
