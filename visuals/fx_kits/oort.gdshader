shader_type spatial;
// Oort's ground patterns: orbits of ice, drawn as broken rings with lumps
// riding on them. Pattern numbers follow `grounds` in oort.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `count` lumps on an orbit `at` out, and the broken line they ride on.
float orbit(float r, float a, float at, float count, float t) {
	float slot = fract((a + t)/TAU*count) - 0.5;
	float lump = 1.0 - smoothstep(0.03, 0.085, length(vec2(slot*TAU/count*at, r - at)));
	return lump + 0.6*line(r - at, 0.025) * smoothstep(0.14, 0.2, abs(slot));
}

float motif(vec2 p, float r, float a, float t) {
	float sun = line(r, 0.09);
	if (pattern == 0) {
		return sun + orbit(r, a, 0.55, 3.0, t);
	}
	if (pattern == 1) {
		// A comet and its tail.
		float tail = (1.0 - smoothstep(-0.3, 0.75, p.y)) * line(p.x, 0.05 + 0.22*max(0.45 - p.y, 0.0)) * step(p.y, 0.45);
		return line(length(p - vec2(0.0, 0.45)), 0.2) + 0.7*tail;
	}
	if (pattern == 2) {
		return orbit(r, a, 0.62, 3.0, t) + line(p.x + 0.08*sin(p.y*9.0 - t*4.0), 0.05) * step(r, 0.5);
	}
	if (pattern == 3) {
		return line(abs(p.x + 0.12*sin(p.y*5.0)) - 0.16, 0.04) * step(r, 0.72);
	}
	if (pattern == 4) {
		return sun + orbit(r, a, 0.34, 3.0, t*1.6) + orbit(r, a, 0.68, 8.0, -t);
	}
	if (pattern == 5) {
		return orbit(r, a, 0.5, 5.0, 0.0);
	}
	if (pattern == 6) {
		return sun + orbit(r, a, 0.45, 3.0, -t*2.0);
	}
	return orbit(r, a, 0.72, 8.0, -t) + 0.6*line(r - 0.4 - 0.3*fract(t*0.7), 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
