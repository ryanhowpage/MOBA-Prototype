shader_type spatial;
// Comedy And Tragedy's ground patterns: two masks with a diamond between them,
// and a round stage in harlequin. Pattern numbers follow `grounds` in gemini.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A face `s` big: a smile for `up` = 1, a frown for -1.
float face(vec2 p, float s, float up) {
	vec2 q = p / s;
	float rim = line(length(q * vec2(1.15, 0.95)) - 0.9, 0.10);
	float eyes = line(length(vec2(abs(q.x) - 0.33, q.y + 0.15)) - 0.10, 0.10);
	float mouth = line(q.y - 0.42 + up * 0.9 * (q.x * q.x - 0.10), 0.10) * step(abs(q.x), 0.45);
	return clamp(rim + eyes + mouth, 0.0, 1.0);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		float two = face(p - vec2(0.46, 0.0), 0.32, 1.0) + face(p + vec2(0.46, 0.0), 0.32, -1.0);
		return two + line(abs(p.x) * 1.5 + abs(p.y) - 0.16, 0.05) + 0.6 * line(abs(p.x) * 1.5 + abs(p.y) - 1.06, 0.03) * step(r, 0.9);
	}
	float net = max(line(fract((p.x * 1.5 + p.y) * 2.6) - 0.5, 0.06), line(fract((p.x * 1.5 - p.y) * 2.6) - 0.5, 0.06));
	return net * step(r, 0.62) * 0.55 + line(r - 0.65, 0.02) + line(r - 0.72, 0.012);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
