shader_type spatial;
// Ghost Orchid's ground patterns: open flowers, drawn as if pressed into the
// deck. Pattern numbers follow `grounds` in torpor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Turned so that one of `n` petals lies along +x.
vec2 fold(float r, float a, float n) {
	float w = 6.2831853 / n;
	float k = mod(a + w * 0.5, w) - w * 0.5;
	return vec2(cos(k), sin(k)) * r;
}

// The outline of a petal from `from` to `to`, and its middle vein.
float petal(vec2 q, float from, float to, float wide) {
	float k = clamp((q.x - from) / (to - from), 0.0, 1.0);
	float half_ = wide * sqrt(max(k * (1.0 - k), 0.0001)) * (0.75 + 0.6 * k) * 2.0;
	float on = step(from, q.x) * step(q.x, to);
	return on * max(line(abs(q.y) - half_, 0.035), 0.6 * line(q.y, 0.016) * step(k, 0.8));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Grains of pollen round a small flower.
		vec2 q = fold(r, a, 5.0);
		float grain = line(length(fold(r, a + 0.4 + 0.05 * t, 14.0) - vec2(0.72, 0.0)), 0.05);
		return petal(q, 0.08, 0.55, 0.16) + grain;
	}
	if (pattern == 1) {
		// Two broad petals and two small.
		vec2 q = vec2(abs(p.x), p.y);
		float up = petal(vec2(q.x * 0.88 + q.y * 0.47, q.y * 0.88 - q.x * 0.47), 0.06, 0.85, 0.24);
		return up + petal(vec2(q.x * 0.80 - q.y * 0.60, q.y * 0.80 + q.x * 0.60), 0.06, 0.60, 0.18);
	}
	if (pattern == 2) {
		// A bud from above: petals lapping round each other.
		float w = a / 6.2831853 * 5.0;
		float lap = fract(w + r * 1.3);
		return line(lap - 0.5, 0.10) * smoothstep(0.08, 0.2, r) * step(r, 0.82) + 0.8 * line(r - 0.82, 0.03);
	}
	if (pattern == 3) {
		// Roots running out, forking once.
		float k = abs(fract(a * 8.0 / 6.2831853) - 0.5) * 6.2831853 / 8.0 * r;
		float bend = 0.03 * sin(r * 16.0 - t);
		return max(line(k - bend - 0.02, 0.022), line(k - bend - 0.02 - max(r - 0.5, 0.0) * 0.35, 0.020)) * smoothstep(0.12, 0.25, r);
	}
	// The great flower: five petals, five narrower behind them, a freckled heart.
	vec2 q = fold(r, a + 0.02 * sin(t * 0.7), 5.0);
	vec2 b = fold(r, a + 0.6283185, 5.0);
	float big = petal(q, 0.14, 0.66, 0.17);
	float far = petal(b, 0.30, 0.80, 0.10) * 0.7;
	float heart = line(r - 0.12, 0.03) + line(length(fold(r, a, 9.0) - vec2(0.20, 0.0)), 0.025);
	return max(max(big, far), heart);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
