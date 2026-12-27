shader_type spatial;
// Accretor's ground patterns: broken plates sorted into orbits round a core.
// Pattern numbers follow `grounds` in accretor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` uneven plates on an orbit `at` wide, turned by `turn`.
float plates(float r, float a, float at, float n, float turn, float w) {
	float s = fract((a + turn) / 6.2831853) * n;
	float odd = hash(vec2(floor(s), n));
	float on = step(0.08 + 0.2*odd, fract(s)) * step(fract(s), 0.92 - 0.15*odd);
	return on * line(r - at - 0.02*(odd - 0.5), w);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return plates(r, a, 0.55, 9.0, t*0.4, 0.09) + line(r - 0.3, 0.04);
	}
	if (pattern == 1) {
		return plates(r, a, 0.7, 13.0, t*0.6, 0.07) + plates(r, a, 0.48, 9.0, t*0.9, 0.06) + plates(r, a, 0.27, 5.0, t*1.4, 0.05);
	}
	if (pattern == 2) {
		// Courses of plating.
		float row = floor(r*5.0);
		float s = fract(a / 6.2831853 * (6.0 + 4.0*row) + 0.5*mod(row, 2.0));
		return max(line(fract(r*5.0) - 0.5, 0.16), line(s - 0.5, 0.05)) * step(0.2, r) * step(r, 0.84);
	}
	if (pattern == 3) {
		float tread = line(abs(fract(p.y*3.0 + abs(p.x)*0.8) - 0.5), 0.16);
		return tread * step(abs(p.x), 0.5) * step(r, 0.86);
	}
	if (pattern == 4) {
		float g = 0.0;
		for (int i = 0; i < 4; i++) {
			float at = 0.2 + 0.18*float(i);
			g += plates(r, a, at, 5.0 + 4.0*float(i), t*(1.1 - 0.2*float(i)) + float(i), 0.045 + 0.01*float(i));
		}
		return g;
	}
	if (pattern == 5) {
		return plates(r, a, 0.6, 5.0, 0.0, 0.1);
	}
	return plates(r, a, 0.45, 6.0, 0.3, 0.12);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
