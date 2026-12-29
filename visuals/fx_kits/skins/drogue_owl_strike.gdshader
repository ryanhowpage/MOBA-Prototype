shader_type spatial;
// Owl Strike's ground patterns: a silver moon, talon marks, a hush.
// Pattern numbers follow `grounds` in drogue.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return crescent(p, 0.55);
	}
	if (pattern == 1) {
		// Three talon cuts and the spur behind.
		float m = 0.0;
		for (int i = -1; i < 2; i++) {
			float x = p.x - float(i) * (0.16 + 0.22 * max(p.y + 0.2, 0.0));
			m = max(m, line(x, max(0.07 * (0.74 - abs(p.y - 0.12) * 1.25), 0.002)) * step(abs(p.y - 0.12), 0.58));
		}
		return max(m, line(p.x, 0.05) * step(-0.72, p.y) * step(p.y, -0.52));
	}
	if (pattern == 2) {
		// Rings that grow quieter as they go out, around the moon.
		return crescent(p, 0.26) + line(fract(r * 5.0 - t * 0.5) - 0.5, 0.16) * smoothstep(0.85, 0.32, r) * step(0.32, r) * 0.7;
	}
	if (pattern == 3) {
		vec2 q = petal(r, a, 8.0);
		return plume(q - vec2(0.0, 0.2), 0.58);
	}
	// Eight talons closing on the spot.
	vec2 q = petal(r, a, 8.0);
	float bend = q.x + 0.35 * (q.y - 0.5) * (q.y - 0.5);
	return crescent(p, 0.22) + line(bend, max(0.10 * (q.y - 0.28), 0.002)) * step(0.30, q.y) * step(q.y, 0.78);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
