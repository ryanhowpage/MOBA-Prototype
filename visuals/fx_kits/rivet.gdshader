shader_type spatial;
// Rivet's ground patterns: rivet rows, dented plate, vents and a driver plate.
// Pattern numbers follow `grounds` in rivet.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float heads = line(length(vec2(fract(a*2.5465) - 0.5, (r - 0.66)*3.4)) - 0.16, 0.12);
	if (pattern == 0) {
		return heads + line(r - 0.3, 0.05);
	}
	if (pattern == 1) {
		return heads + line(abs(p.x) + abs(p.y) - 0.36, 0.06);
	}
	if (pattern == 2) {
		// A dent: creases running out from the shoulder.
		return line(sin(5.0*a + 2.0*sin(6.0*r)), 0.16) * smoothstep(0.15, 0.35, r) * step(r, 0.62) + heads;
	}
	if (pattern == 3) {
		return line(fract(5.0*p.y - 1.5*t) - 0.5, 0.16) * step(abs(p.x), 0.42) * step(abs(p.y), 0.5) + line(r - 0.72, 0.05);
	}
	float plate = max(abs(p.x), abs(p.y));
	return heads + line(plate - 0.44, 0.05) + line(r - 0.24, 0.10);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
