shader_type spatial;
// North Star's ground patterns: eight long rays, and halos with a candle on them.
// Pattern numbers follow `grounds` in lodestar.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` copies of the space round the middle, each with +Y outward.
vec2 petal(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

// Needles from the middle out to `far`, `n` of them.
float rays(float r, float a, float n, float far) {
	vec2 q = petal(r, a, n);
	return (1.0 - smoothstep(0.0, 0.055 * clamp(1.0 - q.y / far, 0.0, 1.0) + 0.004, abs(q.x))) * step(q.y, far);
}

float motif(vec2 p, float r, float a, float t) {
	float star = max(rays(r, a, 8.0, 0.44), rays(r, a + 0.3926991, 4.0, 0.70));
	if (pattern == 1) {
		return star;
	}
	// Candles: a flame shape on the ring at each ray.
	vec2 q = petal(r, a + t * 0.05, 8.0) - vec2(0.0, 0.58);
	float flame = 1.0 - smoothstep(0.03, 0.05, length(vec2(q.x * (1.4 + 6.0 * max(q.y, 0.0)), q.y * 0.6)));
	float halo = line(r - 0.58, 0.018) + 0.6 * line(r - 0.48, 0.012);
	if (pattern == 2) {
		return halo + flame;
	}
	if (pattern == 3) {
		return halo + flame + rays(r, a, 8.0, 0.40);
	}
	if (pattern == 4) {
		return star + halo * 0.7 + flame;
	}
	return rays(r, a, 8.0, 0.55) * 0.7 + 0.5 * line(r - 0.58, 0.02);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
