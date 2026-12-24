shader_type spatial;
// Salvor's ground patterns: cable drums, weld beads, magnet poles, reeling lines.
// Pattern numbers follow `grounds` in salvor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float drum = line(r - 0.24, 0.05);
	if (pattern == 0) {
		return drum + line(r - 0.6, 0.06) * smoothstep(0.0, 0.4, cos(4.0*a));
	}
	if (pattern == 1) {
		// A cable lying slack, coil over coil.
		return line(fract(4.0*r - a/6.2832) - 0.5, 0.16) * step(0.18, r) * step(r, 0.68);
	}
	if (pattern == 2) {
		float seam = line(p.x + 0.35*p.y - 0.12, 0.05) + line(p.y - 0.2*p.x + 0.18, 0.05);
		return (seam + line(r - 0.62, 0.05)) * smoothstep(-0.2, 0.5, sin(26.0*a) + sin(22.0*r)) * step(r, 0.66);
	}
	if (pattern == 3) {
		// Field lines bending from pole to pole.
		float f = r*r / max(abs(p.x) + 0.12, 0.05);
		return line(fract(2.2*f - 0.6*t) - 0.5, 0.16) * step(r, 0.78) * 0.7 + line(r - 0.8, 0.04);
	}
	float lines = line(sin(5.5*a + 0.5*sin(9.0*r + 4.0*t)), 0.10) * smoothstep(0.12, 0.3, r) * step(r, 0.86);
	return lines * smoothstep(-0.6, 0.6, sin(20.0*r + 9.0*t)) + drum;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
