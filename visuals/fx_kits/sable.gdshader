shader_type spatial;
// Sable's ground patterns: three cuts under a thin moon.
// Pattern numbers follow `grounds` in sable.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float cuts(vec2 p, float n) {
	float m = 0.0;
	for (float i = 0.0; i < n; i++) {
		float x = p.x - 0.30 * (i - (n - 1.0) * 0.5) - p.y * 0.25;
		m += (1.0 - smoothstep(0.0, 0.05, abs(x) + 0.10 * p.y * p.y)) * step(abs(p.y), 0.6);
	}
	return m;
}

float motif(vec2 p, float r, float a, float t) {
	float moon = smoothstep(0.02, -0.02, r - 0.66) * smoothstep(-0.02, 0.02, length(p - vec2(0.2, -0.08)) - 0.58);
	if (pattern == 0) {
		return cuts(p, 1.0) + 0.6 * moon;
	}
	if (pattern == 1) {
		return cuts(p, 2.0);
	}
	if (pattern == 2) {
		return line(r - 0.45 - 0.08 * sin(a * 3.0 + t * 2.0), 0.06);
	}
	return moon + cuts(p * 1.3, 3.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
