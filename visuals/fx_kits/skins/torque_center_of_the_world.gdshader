shader_type spatial;
// Center Of The World's ground patterns: layers of the ground from the crust
// to the core, and cracks. Pattern numbers follow `grounds` in
// visuals/fx_kits/torque.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The seams between broken plates, `k` of them across.
float seams(vec2 p, float k) {
	vec2 g = p * k;
	vec2 c0 = floor(g);
	float near = 9.0;
	float next = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = c0 + vec2(float(i), float(j));
			vec2 d = c + 0.15 + 0.7 * vec2(hash(c), hash(c + vec2(17.3, 5.1))) - g;
			float m = length(d);
			next = m < near ? near : min(next, m);
			near = min(near, m);
		}
	}
	return 1.0 - smoothstep(0.02, 0.13, next - near);
}

float motif(vec2 p, float r, float a, float t) {
	float keep = 1.0 - smoothstep(0.70, 0.78, r);
	float core = 1.0 - smoothstep(0.13, 0.18, r);
	if (pattern == 0) {
		// Crust, mantle, core.
		return core + line(r - 0.34, 0.04) + line(r - 0.52, 0.04) + line(r - 0.68, 0.055);
	}
	if (pattern == 1) {
		return seams(p + 3.0, 3.6) * keep;
	}
	if (pattern == 2) {
		// Plates drifting round the core.
		float s = a + t * 0.5;
		vec2 q = vec2(cos(s), sin(s)) * r;
		return core + line(r - 0.30, 0.04) + seams(q + 7.0, 3.0) * keep * step(0.33, r);
	}
	if (pattern == 3) {
		// A drill hole: rings sinking in.
		return line(fract(r * 3.6 + t * 1.2 + a / TAU) - 0.5, 0.14) * keep;
	}
	return core * (0.8 + 0.2 * sin(t * 4.0)) + line(r - 0.27, 0.05) + seams(p + 11.0, 4.2) * keep * step(0.30, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
