shader_type spatial;
// Toy Blocks' ground patterns: a baseplate's studs, and the first row of
// whatever is about to be built on it.
// Pattern numbers follow `grounds` in ../truss.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Round studs, `n` across the middle line: a ring with a lit edge.
float studs(vec2 p, float n) {
	vec2 q = fract(p * n) - 0.5;
	float d = length(q);
	return (1.0 - smoothstep(0.30, 0.35, d)) * (0.45 + 0.55 * smoothstep(0.18, 0.30, d));
}

float block(vec2 p, vec2 half_size, float w) {
	vec2 d = abs(p) - half_size;
	return line(max(d.x, d.y), w);
}

float motif(vec2 p, float r, float a, float t) {
	float plate = studs(p, 4.0) * smoothstep(0.84, 0.76, r);
	if (pattern == 0) {
		return plate * 0.6 + block(p, vec2(0.34), 0.05);
	}
	if (pattern == 1) {
		return plate * 0.55 + line(r - 0.36, 0.05);
	}
	if (pattern == 2) {
		// Bricks end to end.
		return line(abs(p.y) - 0.14, 0.05) * step(abs(p.x), 0.72) + line(fract(p.x * 3.5) - 0.5, 0.10) * step(abs(p.y), 0.14) * step(abs(p.x), 0.72);
	}
	if (pattern == 3) {
		return block(p, vec2(0.26, 0.26), 0.06) + studs(p, 4.0) * step(max(abs(p.x), abs(p.y)), 0.25);
	}
	return studs(p, 5.0) * smoothstep(0.84, 0.76, r) * (0.5 + 0.5 * smoothstep(-0.2, 0.4, sin(r * 9.0 - t * 2.2))) + block(p, vec2(0.30), 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
