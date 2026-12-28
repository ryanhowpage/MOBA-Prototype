shader_type spatial;
// City That Walks's ground patterns: brickwork, streets on a map and rails.
// Pattern numbers follow `grounds` in monolith.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Bricks laid in rings that shift inward by `t`.
float bricks(float r, float a, float n, float t) {
	float row = floor(r * n + t);
	float s = fract(a / 6.2831853 * (8.0 + 2.0 * mod(row, 4.0)) + 0.5 * mod(row, 2.0));
	return max(line(fract(r * n + t) - 0.5, 0.11), line(s - 0.5, 0.035));
}

// Streets: blocks of houses with gaps between them.
float streets(vec2 p, float n) {
	vec2 g = abs(fract(p * n) - 0.5);
	float block = max(g.x, g.y);
	float house = line(block - 0.33, 0.035);
	return house + 0.5 * line(min(g.x, g.y), 0.03) * step(block, 0.33);
}

float motif(vec2 p, float r, float a, float t) {
	float inside = step(r, 0.84);
	if (pattern == 0) {
		return bricks(r, a, 3.5, 0.0) * smoothstep(0.1, 0.25, r) * inside;
	}
	if (pattern == 1) {
		return bricks(r, a, 5.0, t * 0.9) * smoothstep(0.1, 0.25, r) * inside;
	}
	if (pattern == 2) {
		return line(max(abs(p.x), abs(p.y)) - 0.52, 0.05) + 0.7 * streets(p, 2.2) * step(max(abs(p.x), abs(p.y)), 0.48);
	}
	if (pattern == 3) {
		// Rails and their sleepers.
		float rails = line(abs(p.x) - 0.2, 0.04);
		float sleepers = line(fract(p.y * 5.0 - t) - 0.5, 0.16) * step(abs(p.x), 0.32);
		return (rails + 0.6 * sleepers) * inside;
	}
	if (pattern == 4) {
		// The whole town from above, with a ring line round the middle.
		float ring = line(r - 0.62, 0.02) + line(r - 0.68, 0.02) + line(sin(a * 30.0), 0.3) * step(0.61, r) * step(r, 0.69);
		return (streets(p, 3.2) * step(r, 0.57) + ring) * inside * (0.6 + 0.4 * sin(t * 2.0) * sin(p.x * 9.0) * sin(p.y * 7.0));
	}
	return 0.7 * bricks(r, a, 4.0, t * 0.2) * smoothstep(0.2, 0.4, r) * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
