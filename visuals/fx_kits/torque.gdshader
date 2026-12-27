shader_type spatial;
// Torque's ground patterns: gear teeth, clutch plates and a rev counter.
// Pattern numbers follow `grounds` in torque.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float teeth = line(r - 0.55 - 0.05*sign(sin(12.0*a + 4.0*t)), 0.05);
	if (pattern == 0) {
		return teeth + line(r - 0.22, 0.05);
	}
	if (pattern == 1) {
		return line(r - 0.66, 0.08) * step(0.0, cos(a)) + line(r - 0.4, 0.05) * step(0.2, cos(a));
	}
	if (pattern == 2) {
		return teeth + line(r - 0.36, 0.09) * smoothstep(-0.1, 0.3, cos(6.0*a - 3.0*t));
	}
	if (pattern == 3) {
		float jaw = line(r - 0.42, 0.10) * step(cos(a), 0.55);
		return jaw + line(p.x, 0.08) * step(p.y, -0.42) * step(r, 0.8);
	}
	// A dial with its needle in the red.
	float ticks = line(r - 0.68, 0.10) * smoothstep(0.55, 0.9, cos(24.0*a)) * step(-0.5, p.y);
	return ticks + line(r - 0.80, 0.035) + line(a - 0.9 - 0.12*sin(40.0*t), 0.07) * step(r, 0.6);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
