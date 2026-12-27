shader_type spatial;
// Vela's ground patterns: sails, wind and sun, drawn like a sailor's chart.
// Pattern numbers follow `grounds` in vela.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float hub = line(r - 0.14, 0.05);
	if (pattern == 0) {
		// Sail Shot: a narrow heading with a tick on each side.
		return hub + line(p.x, 0.06)*step(r, 0.76)*step(0.2, r) + line(r - 0.5, 0.04)*step(0.72, abs(cos(a)));
	}
	if (pattern == 1) {
		// Unfurl: two bellied sails back to back.
		float belly = abs(p.x) - 0.1 - 0.46*sqrt(max(1.0 - p.y*p.y*2.2, 0.0));
		return line(belly, 0.05)*step(abs(p.y), 0.66) + line(abs(p.x) - 0.1, 0.035)*step(abs(p.y), 0.66);
	}
	if (pattern == 2) {
		// Tack: the zigzag of a boat working upwind.
		float zig = abs(fract(p.y*1.4 + 0.25) - 0.5)*0.9 - 0.22;
		return line(p.x - zig, 0.07)*step(abs(p.y), 0.72) + line(r - 0.78, 0.03);
	}
	if (pattern == 3) {
		// Solar Sail: the sun, with long and short rays.
		float ray = cos(a*8.0 + t*0.5);
		return line(r - 0.3, 0.06) + smoothstep(0.72, 0.95, ray)*step(0.38, r)*step(r, 0.76) + 0.6*smoothstep(0.85, 1.0, -ray)*step(0.38, r)*step(r, 0.58);
	}
	if (pattern == 4) {
		// Trade Wind: long curls all blowing round one way.
		return hub + line(fract(a/6.2831853*3.0 + r*0.9 - t*0.3) - 0.5, 0.09)*step(0.22, r)*(1.0 - smoothstep(0.6, 0.8, r));
	}
	if (pattern == 5) {
		// Full Sail: a compass rose.
		float point = abs(mod(a + 0.7853982, 1.5707963) - 0.7853982);
		return hub + line(r*sin(point) - (0.72 - r*cos(point))*0.2, 0.05)*step(r, 0.74) + line(r - 0.46, 0.03);
	}
	// Solar stack: one small sun.
	return line(r - 0.34, 0.06) + smoothstep(0.8, 1.0, cos(a*6.0 - t))*step(0.42, r)*step(r, 0.66);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
