shader_type spatial;
// Magnetar's ground patterns: iron filings lying along the lines of a magnet.
// Pattern numbers follow `grounds` in magnetar.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The field lines of a dipole lying along `p.y`, `n` to a doubling of size.
float dipole(vec2 p, float n, float shift, float w) {
	float r = length(p) + 0.001;
	float s = abs(p.x) / r;
	float k = log2(r / max(s * s, 0.004)) * n + shift;
	float d = abs(fract(k) - 0.5);
	return (1.0 - smoothstep(0.0, w, d)) * smoothstep(0.06, 0.2, s);
}

float motif(vec2 p, float r, float a, float t) {
	float ripple = 0.75 + 0.25*sin(r*26.0 - t*5.0);
	float pole = 1.0 - smoothstep(0.05, 0.11, r);
	if (pattern == 0) {
		return dipole(p, 1.5, 0.0, 0.14) * step(r, 0.8);
	}
	if (pattern == 1) {
		return dipole(p.yx, 1.5, t*0.3, 0.14) * step(r, 0.8);
	}
	if (pattern == 2) {
		// Dashes of iron pointing straight out.
		float spoke = line(abs(mod(a, PI/12.0) - PI/24.0) - 0.0, 0.05/max(r, 0.2));
		return spoke * step(0.45, fract(r*4.0 - t*0.8)) * smoothstep(0.2, 0.3, r);
	}
	if (pattern == 3) {
		// Every line bends in to the middle.
		float turn = a + 0.9*(1.0 - r);
		float spoke = line(abs(mod(turn, PI/7.0) - PI/14.0), 0.045/max(r, 0.15));
		return spoke * ripple * smoothstep(0.12, 0.25, r) + pole;
	}
	float lean = t*0.35;
	vec2 q = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * p;
	return dipole(q, 1.0, -t*0.4, 0.09) * ripple + pole;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
