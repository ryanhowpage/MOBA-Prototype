shader_type spatial;
// Nutcracker's ground patterns: a walnut, two toy guns, a turning cog, planed
// wood and rows of marching boots. Pattern numbers follow `grounds` in
// broadside.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float slab(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(0.0, 0.03, max(d.x, d.y));
}

// A walnut seen from its side, `s` big: a rim, the seam and its furrows.
float nut(vec2 p, float s) {
	vec2 q = p / s;
	float d = length(q * vec2(1.12, 0.92));
	float furrow = line(sin(q.x * 9.0 + 1.6 * sin(q.y * 7.0)), 0.35) * step(d, 0.86) * 0.55;
	return line(d - 0.94, 0.09) + line(q.x, 0.07) * step(d, 0.95) + furrow;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return nut(p, 0.6);
	}
	if (pattern == 1) {
		vec2 q = vec2(abs(p.x), p.y);
		float barrel = slab(q - vec2(0.50, 0.0), vec2(0.26, 0.075)) + slab(q - vec2(0.76, 0.0), vec2(0.03, 0.11));
		float wheel = line(length(q - vec2(0.36, 0.22)) - 0.13, 0.04) + line(length(q - vec2(0.36, -0.22)) - 0.13, 0.04);
		return clamp(barrel + wheel, 0.0, 1.0);
	}
	if (pattern == 2) {
		// It turns one tooth at a time.
		float tick = floor(t * 3.0) + smoothstep(0.0, 0.35, fract(t * 3.0));
		float b = a + tick * 0.2618;
		float tooth = 0.62 + 0.08 * smoothstep(-0.3, 0.3, sin(b * 12.0));
		float spoke = line(sin(b * 2.5) * r, 0.05) * step(0.2, r) * step(r, 0.52);
		return line(r - tooth, 0.045) + line(r - 0.50, 0.03) + line(r - 0.18, 0.05) + spoke;
	}
	if (pattern == 3) {
		float grain = line(fract(p.y * 5.0 + 0.12 * sin(p.x * 7.0)) - 0.5, 0.16);
		return grain * step(abs(p.x), 0.72) * step(abs(p.y), 0.36);
	}
	// Boots, two by two, going up.
	vec2 g = vec2(p.x * 3.0, p.y * 2.6 + floor(t * 2.5) * 0.5);
	vec2 cell = fract(g) - 0.5;
	float left = slab(cell - vec2(-0.17, 0.10), vec2(0.09, 0.19));
	float right = slab(cell - vec2(0.17, -0.10), vec2(0.09, 0.19));
	return (left + right) * step(r, 0.82);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
