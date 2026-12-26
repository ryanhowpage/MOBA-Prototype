shader_type spatial;
// Raven Court's ground patterns: feathers laid out like a court, and a crown.
// Pattern numbers follow `grounds` in corvid.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// One feather along the way it flies.
		return plume(p + vec2(0.0, 0.62), 1.2);
	}
	if (pattern == 3) {
		// A crown, seen from above: seven points around a band.
		vec2 q = petal(r, a - t * 0.35, 7.0);
		float tip = 1.0 - smoothstep(0.0, 0.03, abs(q.x) - 0.17 * clamp((0.74 - q.y) / 0.34, 0.0, 1.0));
		return max(tip * step(0.40, q.y) * step(q.y, 0.74), line(r - 0.37, 0.05)) + 0.7 * line(r - 0.24, 0.02);
	}
	float n = pattern == 1 ? 9.0 : (pattern == 2 ? 6.0 : 3.0);
	float way = pattern == 2 ? -1.0 : 1.0;
	vec2 q = petal(r, a - t * 0.4 * way, n);
	return plume(vec2(q.x, way > 0.0 ? q.y - 0.24 : 0.80 - q.y), 0.56) + 0.6 * line(r - 0.17, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
