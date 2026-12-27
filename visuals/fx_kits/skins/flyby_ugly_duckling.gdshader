shader_type spatial;
// Ugly Duckling's ground patterns: a pond, its ripples and what falls on it.
// Pattern numbers follow `grounds` in flyby.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float feather(vec2 p, float long_, float wide) {
	float k = clamp(p.y / long_ + 0.5, 0.0, 1.0);
	float half_ = wide * sqrt(max(k * (1.0 - k), 0.0001)) * 2.0;
	float on = step(abs(p.y), long_ * 0.5);
	return on * max(line(abs(p.x) - half_, 0.03), line(p.x, 0.018));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Ripples off a point, open at the front.
		return line(fract(r * 3.6 - t * 0.5) - 0.5, 0.12) * step(0.1, r) * step(r, 0.82) * (0.55 + 0.45 * cos(a * 2.0));
	}
	if (pattern == 1) {
		// Webbed feet, one before the other.
		float s = 0.0;
		for (int i = 0; i < 2; i++) {
			float side = float(i) * 2.0 - 1.0;
			vec2 q = p - vec2(side * 0.26, side * 0.22);
			float w = 0.42;
			float ang = atan(q.x, q.y + 0.28);
			float far = length(q + vec2(0.0, 0.28));
			float web = 0.50 - 0.07 * abs(sin(ang * 7.0));
			s += line(far - web, 0.035) * step(abs(ang), w) + line(abs(ang) * far - w * far, 0.03) * step(far, web) + line(ang * far, 0.025) * step(far, web);
		}
		return s;
	}
	if (pattern == 2) {
		return feather(vec2(p.x * 0.94 + p.y * 0.34, p.y * 0.94 - p.x * 0.34), 1.5, 0.22);
	}
	// Two rings of a still pond, and stars in it.
	float w = TAU / 6.0;
	float k = mod(a + w * 0.5, w) - w * 0.5;
	vec2 q = abs(vec2(cos(k), sin(k)) * r - vec2(0.54, 0.0));
	float star = smoothstep(0.045, 0.0, q.x * q.y * 26.0 + max(q.x, q.y) * 0.32 - 0.02);
	return line(r - 0.80, 0.03) + 0.7 * line(r - 0.28, 0.025) + star;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
