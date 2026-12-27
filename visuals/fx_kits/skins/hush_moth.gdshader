shader_type spatial;
// Moth's ground patterns: dusty wings, and moths going round a small light.
// Pattern numbers follow `grounds` in hush.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float lamp = smoothstep(0.16, 0.0, r) + 0.35 * smoothstep(0.34, 0.0, r);
	if (pattern == 0) {
		return moth(p, 0.72);
	}
	if (pattern == 1) {
		// Five of them circling the light.
		vec2 q = petal(r, a - t * 0.55, 5.0);
		return moth(vec2(-(q.y - 0.55), q.x), 0.27) + lamp + 0.5 * line(r - 0.28, 0.02);
	}
	if (pattern == 3) {
		// Every wing opens at once.
		vec2 q = petal(r, a + t * 0.12, 6.0);
		float w = blob(q, vec2(0.0, 0.50), vec2(0.21, 0.31), 0.0);
		float eye = line(length(q - vec2(0.0, 0.58)) - 0.09, 0.04);
		return max(w * 0.7 - 0.6 * blob(q, vec2(0.0, 0.58), vec2(0.13), 0.0), eye) + lamp;
	}
	return moth(p, 0.66) + 0.4 * line(r - 0.74, 0.02);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
