shader_type spatial;
// Lily Of The Valley's ground patterns: a small plant seen from above, a ring
// of bell flowers with dew between them, one blossom, folded leaves, and a
// whole garland. Pattern numbers follow `grounds` in knell.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` copies of the space round the middle, each with +Y outward.
vec2 petal(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

// A six-pointed blossom of size `s` seen from below, its middle at the origin.
float blossom(vec2 p, float s) {
	float r = length(p) / s;
	float lobe = 0.80 + 0.20 * cos(atan(p.x, p.y) * 6.0);
	return line(r - lobe, 0.13) + 0.8 * (1.0 - smoothstep(0.14, 0.24, r)) + 0.35 * step(r, lobe);
}

// A long leaf from `from` to `to` along +Y, half `w` wide.
float leaf(vec2 q, float from, float to, float w) {
	float k = clamp((q.y - from) / (to - from), 0.0, 1.0);
	float half_ = w * sin(3.14159 * k);
	float there = step(from, q.y) * step(q.y, to);
	return there * (line(abs(q.x) - half_, 0.014) + 0.6 * line(q.x, 0.008));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return blossom(p, 0.30) + leaf(petal(r, a, 3.0), 0.36, 0.82, 0.13);
	}
	if (pattern == 1) {
		float drops = 1.0 - smoothstep(0.012, 0.022, length(petal(r, a + 0.2618, 12.0) - vec2(0.0, 0.70)));
		return blossom(petal(r, a, 12.0) - vec2(0.0, 0.84), 0.07) * 0.8 + drops + 0.5 * line(fract(r * 5.0 - 0.6 * t) - 0.5, 0.06);
	}
	if (pattern == 2) {
		return blossom(p, 0.34) * 0.9 + leaf(petal(r, a + 0.05 * sin(t), 6.0), 0.42, 0.86, 0.09) * 0.8;
	}
	if (pattern == 3) {
		return leaf(petal(r, a + 0.3 * t, 7.0), 0.30, 0.84, 0.13) + line(r - 0.26, 0.02);
	}
	return blossom(petal(r, a - 0.1 * t, 6.0) - vec2(0.0, 0.64), 0.17) + leaf(petal(r, a - 0.1 * t + 0.5236, 6.0), 0.24, 0.80, 0.07) + blossom(p, 0.18);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
