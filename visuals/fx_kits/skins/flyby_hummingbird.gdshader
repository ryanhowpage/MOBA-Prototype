shader_type spatial;
// Hummingbird's ground patterns: blossoms, and wings in a blur. Pattern numbers
// follow `grounds` in flyby.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

vec2 fold(float r, float a, float n) {
	float w = 6.2831853 / n;
	float k = mod(a + w * 0.5, w) - w * 0.5;
	return vec2(cos(k), sin(k)) * r;
}

float petal(vec2 q, float from, float to, float wide) {
	float k = clamp((q.x - from) / (to - from), 0.0, 1.0);
	float half_ = wide * sqrt(max(k * (1.0 - k), 0.0001)) * (0.8 + 0.5 * k) * 2.0;
	return step(from, q.x) * step(q.x, to) * max(line(abs(q.y) - half_, 0.035), 0.5 * line(q.y, 0.016) * step(k, 0.7));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return petal(fold(r, a, 6.0), 0.12, 0.80, 0.20) + line(r - 0.09, 0.035);
	}
	if (pattern == 1) {
		// Wing fans, three to a side.
		float side = abs(p.x);
		float s = 0.0;
		for (int i = 0; i < 3; i++) {
			s += line(length(vec2(side * 0.8, p.y + 0.1)) - 0.34 - 0.19 * float(i), 0.045) * smoothstep(0.12, 0.35, side);
		}
		return s;
	}
	if (pattern == 2) {
		return petal(fold(r, a, 8.0), 0.20, 0.82, 0.15) + line(r - 0.16, 0.03);
	}
	// A figure eight.
	float eight = abs(p.y) - 0.62 * abs(p.x) * sqrt(max(1.0 - p.x * p.x / 0.62, 0.0001));
	return line(eight, 0.055) * step(abs(p.x), 0.79);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
