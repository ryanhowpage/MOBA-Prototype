shader_type spatial;
// Item zones' ground patterns: a sealed ward, a mending field, a shock of hard
// light and a wave of clean light. Numbers follow `grounds` in item.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Small hexagonal cells that light up in turn, faint in the middle.
		vec2 q = p * 7.0;
		vec2 s = vec2(1.0, 1.7320508);
		vec2 g = mod(q, s) - s * 0.5;
		vec2 h = mod(q - s * 0.5, s) - s * 0.5;
		vec2 c = dot(g, g) < dot(h, h) ? g : h;
		vec2 id = q - c;
		float d = 0.5 - max(abs(c.x), dot(abs(c), s * 0.5));
		float lit = step(0.8, fract(sin(dot(id, vec2(12.7, 31.3))) * 43.7 + t * 0.25));
		return (0.5 * (1.0 - smoothstep(0.02, 0.06, d)) + 0.35 * lit) * smoothstep(0.1, 0.8, r);
	}
	if (pattern == 1) {
		// A broad cross in the middle and slow ripples out to the edge.
		vec2 q = abs(p);
		float cross_d = min(max(q.x - 0.035, q.y - 0.3), max(q.y - 0.035, q.x - 0.3));
		float ripple = fract(r * 1.6 - t);
		return 0.5 * (1.0 - smoothstep(0.0, 0.02, cross_d)) + 0.4 * smoothstep(0.7, 0.95, ripple) * (1.0 - smoothstep(0.95, 1.0, ripple)) * smoothstep(0.25, 0.4, r);
	}
	if (pattern == 2) {
		float seg = abs(fract(a * 6.0 / TAU) - 0.5);
		return line(r - 0.62 - seg * 0.35, 0.05) + 0.6 * line(r - 0.36 - seg * 0.35, 0.04);
	}
	return line(r - 0.8, 0.03) + 0.6 * line(r - 0.58, 0.02) + 0.35 * line(r - 0.36, 0.015);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
