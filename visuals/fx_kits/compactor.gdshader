shader_type spatial;
// Compactor's ground patterns: a pressed square, an open hatch, two rows of
// teeth, warning chevrons and a bitten ring. Pattern numbers follow `grounds`
// in compactor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	vec2 q = abs(p);
	float box = max(q.x, q.y);
	if (pattern == 0) {
		// A cube's straps, seen from above.
		float straps = max(line(q.x - 0.12, 0.05), line(q.y - 0.12, 0.05)) * step(box, 0.5);
		return max(line(box - 0.52, 0.05), straps * 0.6);
	}
	if (pattern == 1) {
		// A hatch, with arrows running in from both sides.
		float hatch = line(box - 0.34, 0.05);
		float v = fract(q.x * 3.0 + q.y * 1.2 + t);
		return max(hatch, smoothstep(0.7, 0.85, v) * step(0.42, q.x) * step(q.y, 0.3) * step(r, 0.88));
	}
	if (pattern == 2) {
		// Two toothed edges closing on the middle.
		float shut = 0.42 * abs(sin(t * 1.6));
		float teeth = abs(fract(p.y * 5.0) - 0.5) * 0.3;
		return line(q.x - shut - teeth, 0.06) * step(r, 0.86);
	}
	if (pattern == 3) {
		// Hazard stripes around a square drop zone.
		float stripes = smoothstep(0.42, 0.5, abs(fract((p.x + p.y) * 3.2 - t * 0.8) - 0.5) * 1.0 + 0.14);
		return max(stripes * step(0.5, box) * step(box, 0.68), line(box - 0.72, 0.04));
	}
	float bite = 0.62 + 0.09 * abs(sin(a * 5.0)) * smoothstep(0.0, 0.7, sin(a));
	return line(r - bite, 0.07) + 0.6 * line(r - 0.3, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
