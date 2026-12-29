shader_type spatial;
// Grand Design's ground patterns: the gear train under a working sky.
// Pattern numbers follow `grounds` in visuals/fx_kits/orrery.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The rim of a gear at `at` with `n` teeth, turned by `turn`.
float gear(vec2 p, vec2 at, float size, float n, float turn) {
	vec2 q = p - at;
	float d = length(q);
	float w = atan(q.y, q.x) * n + turn * n;
	float edge = size + 0.045 * smoothstep(-0.3, 0.3, sin(w));
	float spokes = line(sin(atan(q.y, q.x) * 2.0 + turn * 2.0) * d, 0.035) * step(d, size - 0.06);
	return line(d - edge, 0.035) + line(d - size + 0.09, 0.02) + 0.6 * spokes;
}

float planet(vec2 p, float far, float a, float size) {
	return 1.0 - smoothstep(size - 0.02, size, length(p - far * vec2(cos(a), sin(a))));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return line(r - 0.66, 0.025) + planet(p, 0.66, t * 1.6, 0.085) + gear(p, vec2(0.0), 0.32, 12.0, t * 0.8);
	}
	if (pattern == 2) {
		float g = line(p.y, 0.02) * step(r, 0.8) + (1.0 - smoothstep(0.13, 0.15, r));
		for (int i = 1; i < 4; i++) {
			g += planet(p, 0.22 * float(i), 0.0, 0.05 + 0.012 * float(i)) + planet(p, 0.22 * float(i), PI, 0.045);
		}
		return g + 0.6 * line(r - 0.74, 0.02);
	}
	if (pattern == 3) {
		// Spin: the train runs.
		return gear(p, vec2(-0.30, 0.0), 0.38, 14.0, t * 1.5) + gear(p, vec2(0.38, 0.0), 0.24, 9.0, -t * 2.33);
	}
	if (pattern == 4) {
		// Grand Orrery: a toothed ring round the sun and its tracks.
		float g = 1.0 - smoothstep(0.11, 0.13, r);
		for (int i = 0; i < 3; i++) {
			float far = 0.26 + 0.15 * float(i);
			g += line(r - far, 0.012) + planet(p, far, t * (1.4 - 0.3 * float(i)) + 2.1 * float(i), 0.045 + 0.01 * float(i));
		}
		return g + line(r - 0.72 - 0.035 * smoothstep(-0.3, 0.3, sin(a * 32.0 + t * 6.0)), 0.03);
	}
	return line(r - 0.6, 0.025) + planet(p, 0.6, t * 1.6, 0.09) + (1.0 - smoothstep(0.1, 0.12, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
