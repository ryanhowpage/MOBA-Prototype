shader_type spatial;
// Tennis Pro's ground patterns: a ball, two nets, tubes of balls, a slide mark
// and a court. Pattern numbers follow `grounds` in broadside.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float slab(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(0.0, 0.03, max(d.x, d.y));
}

// A ball `s` wide with its two seams.
float ball(vec2 p, float s) {
	float d = length(p) / s;
	float seam = line(length(vec2(abs(p.x) - s * 1.15, p.y)) / s - 0.8, 0.10);
	return (1.0 - smoothstep(0.92, 1.0, d)) * (1.0 - seam);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return ball(p, 0.46) + line(r - 0.68, 0.03);
	}
	if (pattern == 1) {
		vec2 q = vec2(abs(p.x) - 0.42, p.y);
		float mesh = max(line(fract(q.x * 9.0) - 0.5, 0.14), line(fract(q.y * 9.0) - 0.5, 0.14)) * slab(q, vec2(0.10, 0.58));
		return mesh + line(abs(q.x) - 0.11, 0.025) * step(abs(p.y), 0.62) + ball(vec2(abs(p.x) - 0.74, p.y), 0.11);
	}
	if (pattern == 2) {
		float seg = a / 6.2831853 * 5.0 + t * 0.5;
		return ball(vec2((fract(seg) - 0.5) * 0.72, r - 0.54), 0.15) + line(r - 0.28, 0.03) + 0.5 * line(r - 0.8, 0.03);
	}
	if (pattern == 3) {
		float scrape = slab(vec2(p.x, abs(p.y) - 0.18), vec2(0.72, 0.06));
		return scrape * (0.5 + 0.5 * hash(floor(p * 22.0)));
	}
	// Half a court.
	float box = max(abs(p.x) - 0.48, abs(p.y) - 0.62);
	float lines = line(box, 0.035) + line(p.y, 0.03) * step(abs(p.x), 0.48) + line(p.x, 0.025) * step(abs(p.y), 0.34);
	return lines + line(abs(p.y) - 0.34, 0.025) * step(abs(p.x), 0.48);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
