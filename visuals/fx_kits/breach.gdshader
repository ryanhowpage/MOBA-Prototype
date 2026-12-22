shader_type spatial;
// Breach's ground patterns: charge rings, rippling plates and torn hull.
// Pattern numbers follow `grounds` in breach.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float wedge = abs(fract(a * 6.0 / TAU) - 0.5);
	if (pattern == 0) {
		float arrow = line(p.y + abs(p.x) * 0.9 - 0.3, 0.06) + line(p.y + abs(p.x) * 0.9 - 0.02, 0.05);
		return arrow * step(abs(p.x), 0.45);
	}
	if (pattern == 1) {
		// Charges wired round a ring, all pointing in.
		float block = step(0.27, wedge) * line(r - 0.60, 0.10);
		return block + line(r - 0.42, 0.03) + (1.0 - smoothstep(0.10, 0.18, r));
	}
	if (pattern == 2) {
		float roll = fract(r * 3.2 - t * 0.9);
		float plates = step(0.06, abs(fract(a * (4.0 + floor(r * 3.2) * 3.0) / TAU) - 0.5) * 2.0);
		return smoothstep(0.35, 0.8, roll) * step(roll, 0.86) * plates * step(0.14, r) * step(r, 0.78);
	}
	if (pattern == 3) {
		float slab = line(r * cos(mod(a, TAU / 6.0) - PI / 6.0) - 0.52, 0.09);
		return slab * step(0.06, 0.5 - wedge) + 0.5 * line(r - 0.3, 0.04);
	}
	// Jagged petals round a hole.
	float jag = abs(fract(a * 9.0 / TAU + 0.12 * sin(r * 14.0)) - 0.5) * 2.0;
	float rip = line(r - 0.36 - 0.3 * jag, 0.05);
	float seam = line((jag - 0.02) * r, 0.05) * step(0.4, r) * step(r, 0.76);
	return rip + seam + 0.7 * (1.0 - smoothstep(0.18, 0.34, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
