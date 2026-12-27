shader_type spatial;
// Dragon Gate's ground patterns: studded doors, cloud curls and a dragon ring.
// Pattern numbers follow `grounds` in visuals/fx_kits/bulkhead.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return max(d.x, d.y);
}

// `n` cloud curls round the ring at `at`, each a small spiral.
float clouds(float r, float a, float at, float n, float size) {
	float k = a * n / TAU;
	vec2 q = vec2((fract(k) - 0.5) * TAU / n * at, r - at) / size;
	float d = length(q);
	float s = fract(d * 1.5 - atan(q.y, q.x) / TAU);
	return line(s - 0.5, 0.22) * step(d, 1.0) * smoothstep(0.05, 0.2, d);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		float leaf = line(box(vec2(abs(p.x) - 0.24, p.y), vec2(0.20, 0.46)), 0.045);
		vec2 c = fract(vec2(abs(p.x) * 6.0, p.y * 5.0)) - 0.5;
		return leaf + (1.0 - smoothstep(0.14, 0.24, length(c))) * step(box(vec2(abs(p.x) - 0.24, p.y), vec2(0.17, 0.42)), 0.0);
	}
	if (pattern == 1) {
		// Eight studded leaves round the rim.
		float seg = fract(a * 8.0 / TAU);
		float frame_ = max(line(r - 0.74, 0.03), line(r - 0.46, 0.03)) + line(seg - 0.5, 0.03) * step(0.46, r) * step(r, 0.74);
		vec2 stud = vec2(fract(seg * 4.0) - 0.5, (r - 0.60) * 7.0);
		return frame_ + (1.0 - smoothstep(0.15, 0.28, length(vec2(stud.x, fract(stud.y + 0.5) - 0.5)))) * step(0.49, r) * step(r, 0.71);
	}
	if (pattern == 2) {
		// The knocker, with cloud round it.
		return line(r - 0.34, 0.06) + (1.0 - smoothstep(0.08, 0.14, r)) + clouds(r, a, 0.62, 8.0, 0.15);
	}
	if (pattern == 3) {
		return clouds(r, a + t * 0.12, 0.60, 7.0, 0.18) + clouds(r, a - t * 0.12, 0.28, 4.0, 0.13);
	}
	// Two dragons chasing round a pearl.
	float k = fract(a / TAU * 2.0 + t * 0.06);
	float body = r - 0.56 - 0.07 * sin(k * TAU * 4.0);
	float scale_ = 0.6 + 0.4 * step(0.35, fract(k * 26.0));
	return line(body, 0.075 * sqrt(max(k * (1.0 - k) * 3.0, 0.0)) + 0.001) * scale_ * step(0.04, k) + (1.0 - smoothstep(0.10, 0.16, r)) + clouds(r, a, 0.76, 14.0, 0.09);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
