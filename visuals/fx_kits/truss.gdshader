shader_type spatial;
// Truss's ground patterns: survey marks, a turret plan, wall footings, a trip
// ring and the Keystone's grid.
// Pattern numbers follow `grounds` in truss.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float ticks = line(r - 0.70, 0.07) * smoothstep(0.6, 0.9, cos(12.0*a));
	if (pattern == 0) {
		return ticks + line(max(abs(p.x), abs(p.y)) - 0.34, 0.05);
	}
	if (pattern == 1) {
		float legs = line(sin(1.5*a), 0.10) * step(0.2, r) * step(r, 0.6);
		return ticks + legs + line(r - 0.2, 0.05);
	}
	if (pattern == 2) {
		return line(p.y, 0.10) * step(abs(p.x), 0.7) + line(fract(5.0*p.x) - 0.5, 0.12) * step(abs(p.y), 0.25) * step(abs(p.x), 0.7);
	}
	if (pattern == 3) {
		return line(r - 0.55, 0.05) * smoothstep(-0.2, 0.3, cos(3.0*a - 2.0*t)) + line(r - 0.18, 0.06);
	}
	vec2 g = abs(fract(p*3.5) - 0.5);
	return ticks + line(min(g.x, g.y), 0.05) * 0.6 * step(r, 0.62) + line(r - 0.62, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
