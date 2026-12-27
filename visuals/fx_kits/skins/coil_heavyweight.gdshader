shader_type spatial;
// Heavyweight's ground patterns: a boxing ring seen from the lights. Numbers
// follow `grounds` in coil.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The ropes: a square of side 2 * `half_`, with a post at each corner.
float ring_at(vec2 p, float half_, float w) {
	vec2 q = abs(p);
	float rope = line(max(q.x, q.y) - half_, w);
	return max(rope, 1.0 - smoothstep(0.05, 0.07, length(q - vec2(half_))));
}

float glove(vec2 p, float s) {
	vec2 q = p / s;
	float palm = 1.0 - smoothstep(0.9, 1.0, length((q - vec2(0.05, -0.2)) / vec2(0.56, 0.58)));
	float thumb = 1.0 - smoothstep(0.9, 1.0, length((q - vec2(-0.56, 0.08)) / vec2(0.2, 0.38)));
	float cuff = step(abs(q.x - 0.05), 0.36) * step(0.46, q.y) * step(q.y, 0.84);
	return max(max(palm, thumb), cuff);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return glove(p, 0.42) * 0.9 + ring_at(p, 0.56, 0.03);
	}
	if (pattern == 1) {
		// Magnet Spin: the ring turning with him.
		float c = cos(t * 2.0);
		float s = sin(t * 2.0);
		vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
		return ring_at(q, 0.54, 0.035) + 0.7 * ring_at(q, 0.42, 0.025);
	}
	if (pattern == 2) {
		return ring_at(p, 0.56, 0.035) + 0.7 * ring_at(p, 0.47, 0.022) + 0.5 * line(r - 0.2, 0.04);
	}
	if (pattern == 3) {
		return glove(vec2(p.x + 0.3, p.y), 0.3) + glove(vec2(0.3 - p.x, p.y), 0.3);
	}
	return ring_at(p, 0.58, 0.03) + 0.8 * ring_at(p, 0.52, 0.022) + 0.6 * ring_at(p, 0.46, 0.018) + 0.6 * line(r - 0.2, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
