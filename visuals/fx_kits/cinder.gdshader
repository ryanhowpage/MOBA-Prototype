shader_type spatial;
// Cinder's ground patterns: streaks of something that came in too fast.
// Pattern numbers follow `grounds` in cinder.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float core = 1.0 - smoothstep(0.10, 0.20, r);
	float streak = pow(max(abs(sin(a*7.0 + 4.0*hash(vec2(floor(a*2.2), 1.0)))), 0.0001), 14.0);
	if (pattern == 0) {
		return core + streak * smoothstep(0.75, 0.3, r) * smoothstep(0.15, 0.3, r);
	}
	if (pattern == 1) {
		return core + line(r - 0.62 - 0.08*a/3.14159, 0.09) * smoothstep(-0.6, 0.6, cos(a));
	}
	if (pattern == 2) {
		return core + line(r - 0.42, 0.07) + line(r - 0.68, 0.05) * step(0.0, sin(a*12.0));
	}
	if (pattern == 3) {
		// A bow shock.
		return line(p.y + 0.9*p.x*p.x - 0.35, 0.08) + line(p.y + 1.3*p.x*p.x - 0.02, 0.06);
	}
	return core + streak * smoothstep(0.85, 0.2, r) + line(r - 0.5 - 0.12*sin(4.0*a + 2.0*t), 0.06);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
