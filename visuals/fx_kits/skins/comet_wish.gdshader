shader_type spatial;
// Wish's ground patterns: hoofprints of light, and the star itself.
// Pattern numbers follow `grounds` in visuals/fx_kits/comet.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/small_heroes.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return max(hoof(p - vec2(-0.28, 0.26), 0.62), hoof(p - vec2(0.28, -0.26), 0.62));
	}
	if (pattern == 1) {
		// A shooting star along the way it flies.
		float tail = fill_(abs(p.x) - 0.17 * clamp(p.y + 0.9, 0.0, 1.0), 0.05) * step(p.y, 0.4) * smoothstep(-0.9, 0.3, p.y);
		return max(star(p - vec2(0.0, 0.42), 0.72), 0.6 * tail * (0.6 + 0.4 * sin(p.y * 30.0 + t * 12.0)));
	}
	if (pattern == 2) {
		vec2 q = slice(r, a + t * 0.35, 7.0);
		return max(star(q - vec2(0.0, 0.62), 0.34), 0.5 * line(r - 0.40, 0.02));
	}
	if (pattern == 3) {
		// Hooves all the way round, and the sweep of the tail.
		vec2 q = slice(r, a, 9.0);
		float sweep = fract(a / 6.2831853 * 2.0 + t * 0.9);
		return max(hoof(vec2(q.y - 0.62, -q.x), 0.30), 0.6 * sweep * sweep * line(r - 0.38, 0.09));
	}
	vec2 q = slice(r, a, 10.0);
	return max(star(p, 0.95), 0.7 * fill_(abs(q.x) - 0.02, 0.02) * step(0.5, r) * step(r, 0.8));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
