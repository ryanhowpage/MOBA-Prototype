shader_type spatial;
// Sky Whale's ground patterns: a flock from above, and strings of light.
// Pattern numbers follow `grounds` in visuals/fx_kits/kite.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/small_heroes.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float beat = sin(t * 7.0);
	if (pattern == 0) {
		float m = bird(p - vec2(0.0, 0.42), 0.55, beat);
		m = max(m, max(bird(p - vec2(-0.36, -0.12), 0.45, -beat), bird(p - vec2(0.36, -0.12), 0.45, -beat)));
		return max(m, 0.45 * line(p.x, 0.012) * step(p.y, 0.3));
	}
	if (pattern == 1) {
		// Wind, wound twice round.
		float turn = fract(a / 3.1415927 - r * 1.6 + t * 0.7);
		return smoothstep(0.62, 0.95, turn) * smoothstep(0.12, 0.3, r) * (1.0 - smoothstep(0.78, 0.9, r));
	}
	if (pattern == 2) {
		vec2 q = slice(r, a, 8.0);
		return max(bird(q - vec2(0.0, 0.58), 0.36, beat), 0.5 * fill_(abs(q.x) - 0.01, 0.015) * step(0.12, r) * step(r, 0.45));
	}
	if (pattern == 3) {
		// Two rings of birds flying round, each on its string.
		vec2 q = slice(r, a - t * 0.5, 9.0);
		vec2 k = slice(r, a + t * 0.6, 5.0);
		float m = bird(vec2(q.y - 0.66, -q.x), 0.26, beat);
		m = max(m, bird(vec2(k.y - 0.34, k.x), 0.26, -beat));
		return max(m, 0.45 * max(line(r - 0.66, 0.01), line(r - 0.34, 0.01)));
	}
	vec2 q = slice(r, a - t * 0.8, 4.0);
	return max(bird(vec2(q.y - 0.52, -q.x), 0.42, beat), 0.5 * line(r - 0.52, 0.015));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
