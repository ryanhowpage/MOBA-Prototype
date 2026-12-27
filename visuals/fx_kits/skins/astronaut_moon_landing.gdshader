shader_type spatial;
// Moon Landing's ground patterns: stars, and craters in the dust.
// Pattern numbers follow `grounds` in visuals/fx_kits/astronaut.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/small_heroes.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return max(star(p, 1.3), 0.5 * line(r - 0.74, 0.02));
	}
	if (pattern == 1) {
		// A star on a string.
		return max(star(p - vec2(0.0, 0.34), 0.8), line(p.x - 0.05 * sin(p.y * 9.0), 0.03) * step(p.y, 0.05) * step(-0.8, p.y));
	}
	if (pattern == 2) {
		vec2 q = slice(r, a - t * 0.3, 8.0);
		return max(star(q - vec2(0.0, 0.62), 0.36), 0.6 * line(r - 0.36, 0.025));
	}
	if (pattern == 3) {
		// A crater with its rays.
		vec2 q = slice(r, a, 9.0);
		float ray = fill_(abs(q.x) - 0.05 * (0.85 - r), 0.02) * step(0.34, r);
		return max(max(line(r - 0.30, 0.05), 0.6 * line(r - 0.22, 0.02)), 0.75 * ray);
	}
	vec2 q = slice(r, a + t * 0.2, 5.0);
	return max(max(star(p, 0.6), star(q - vec2(0.0, 0.62), 0.30)), 0.5 * line(r - 0.40, 0.02));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
