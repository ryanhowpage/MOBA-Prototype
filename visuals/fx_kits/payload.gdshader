shader_type spatial;
// Payload's ground patterns: map grids, brackets and range marks.
// Pattern numbers follow `grounds` in payload.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The four corners of a square of half size `s`.
float bracket(vec2 p, float s, float w) {
	vec2 q = abs(p);
	float edge = max(line(q.x - s, w) * step(q.y, s), line(q.y - s, w) * step(q.x, s));
	return edge * step(s * 0.45, min(q.x, q.y));
}

float motif(vec2 p, float r, float a, float t) {
	float dot_ = 1.0 - smoothstep(0.05, 0.09, r);
	if (pattern == 0) {
		return dot_ + bracket(p, 0.4, 0.04);
	}
	if (pattern == 1) {
		// A grid square with the spot marked.
		float grid = max(line(fract(p.x * 2.5 + 0.5) - 0.5, 0.05), line(fract(p.y * 2.5 + 0.5) - 0.5, 0.05));
		return dot_ + bracket(p, 0.5 - 0.06 * sin(t * 6.0), 0.05) + 0.3 * grid * step(r, 0.78);
	}
	if (pattern == 2) {
		float sweep = fract((a / 6.2831853) - t * 0.4);
		return line(r - 0.6, 0.03) + pow(sweep, 5.0) * step(r, 0.6) * 0.7;
	}
	if (pattern == 3) {
		// Low swirls under the smoke.
		float w = sin(a * 3.0 + r * 7.0 - t * 1.1) + sin(a * 2.0 - r * 5.0 + t * 0.8);
		return smoothstep(0.7, 1.5, w) * 0.45;
	}
	if (pattern == 4) {
		// Kill box: brackets closing on brackets.
		float s = fract(t * 0.9);
		return dot_ + bracket(p, 0.56, 0.055) + bracket(p, mix(0.56, 0.12, s), 0.04) * (1.0 - s)
				+ (line(p.x, 0.02) + line(p.y, 0.02)) * step(0.6, r) * step(r, 0.76);
	}
	if (pattern == 5) {
		return dot_ + bracket(p.yx * mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)), 0.42, 0.045);
	}
	return dot_ + bracket(p, 0.3, 0.04) + bracket(p, 0.52, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
