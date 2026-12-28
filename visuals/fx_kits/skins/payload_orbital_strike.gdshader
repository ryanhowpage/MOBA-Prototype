shader_type spatial;
// Orbital Strike's ground patterns: a round gunsight seen from above.
// Pattern numbers follow `grounds` in visuals/fx_kits/payload.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Four long ticks from `from` to `to`, turned by `turn`.
float ticks(vec2 p, float r, float from, float to, float turn, float w) {
	vec2 q = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	return line(min(abs(q.x), abs(q.y)), w) * step(from, r) * step(r, to);
}

float mils(float r, float a, float far, float n) {
	return step(0.86, cos(a * n)) * step(far - 0.05, r) * step(r, far);
}

float motif(vec2 p, float r, float a, float t) {
	float dot_ = 1.0 - smoothstep(0.045, 0.075, r);
	if (pattern == 1) {
		return dot_ + line(r - 0.42, 0.045) + ticks(p, r, 0.28, 0.76, 0.0, 0.035) + 0.7 * mils(r, a, 0.42, 24.0);
	}
	if (pattern == 2) {
		float sweep = fract((a / TAU) - t * 0.4);
		return line(r - 0.66, 0.03) + pow(sweep, 5.0) * step(r, 0.66) * 0.7 + 0.6 * mils(r, a, 0.64, 24.0) + ticks(p, r, 0.0, 0.2, 0.0, 0.02);
	}
	if (pattern == 3) {
		float w = sin(a * 3.0 + r * 7.0 - t * 1.1) + sin(a * 2.0 - r * 5.0 + t * 0.8);
		return smoothstep(0.7, 1.5, w) * 0.45;
	}
	if (pattern == 4) {
		// The big one: rings closing on rings, marks turning round them.
		float s = fract(t * 0.9);
		return dot_ + line(r - 0.62, 0.05) + line(r - mix(0.62, 0.12, s), 0.035) * (1.0 - s) + mils(r, a + t * 0.5, 0.74, 32.0) + ticks(p, r, 0.40, 0.76, 0.0, 0.035);
	}
	if (pattern == 5) {
		return dot_ + line(r - 0.36, 0.05) + ticks(p, r, 0.24, 0.62, 0.785, 0.045);
	}
	return dot_ + line(r - 0.5, 0.04) + ticks(p, r, 0.4, 0.64, 0.0, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
