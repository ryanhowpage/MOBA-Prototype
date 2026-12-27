shader_type spatial;
// Last Campfire's ground patterns: firelight, pines, and the bear's own paw.
// Pattern numbers follow `grounds` in visuals/fx_kits/bivouac.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/small_heroes.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	vec2 q = slice(r, a, 9.0);
	// Rays of firelight that breathe.
	float ray = fill_(abs(q.x) - 0.10 * r * (1.0 + 0.15 * sin(t * 5.0 + floor(a * 1.43) * 2.0)), 0.03) * smoothstep(0.24, 0.36, r) * (1.0 - r);
	if (pattern == 1) {
		vec2 k = vec2(p.x + 0.16 * sign(sin(p.y * 7.0)), mod(p.y, 0.449) - 0.22);
		return paw(k, 0.40);
	}
	if (pattern == 2) {
		// A patchwork blanket.
		vec2 c = abs(fract(p * 2.2) - 0.5);
		float seam = 1.0 - smoothstep(0.0, 0.05, 0.5 - max(c.x, c.y));
		vec2 id = floor(p * 2.2);
		return max(seam, 0.45 * mod(id.x + id.y, 2.0));
	}
	if (pattern == 3) {
		return max(paw(p + vec2(0.0, 0.03), 1.25), 0.4 * line(r - 0.76, 0.02));
	}
	if (pattern == 4) {
		vec2 w = slice(r, a, 11.0);
		return max(pine(vec2(w.x, w.y - 0.66), 0.30), 0.8 * ray * step(r, 0.5) + 0.5 * line(r - 0.5, 0.02));
	}
	return max(ray, 0.6 * line(r - 0.22, 0.03));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
