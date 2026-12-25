shader_type spatial;
// Goobler's ground patterns: a sun and the loops that leap off it.
// Pattern numbers follow `grounds` in goobler.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `count` arches standing on a circle `at` wide.
float loops(float r, float a, float count, float at, float size) {
	float s = 6.2831853/count;
	float b = mod(a, s) - 0.5*s;
	vec2 q = vec2(r*cos(b) - at, r*sin(b));
	return line(length(q*vec2(0.8, 1.2)) - size, 0.045)*step(0.0, q.x);
}

float motif(vec2 p, float r, float a, float t) {
	float sun = line(r - 0.24, 0.05);
	if (pattern == 0) {
		return line(r - 0.5 - 0.05*sin(3.0*a + 4.0*t), 0.05) + line(length(p - vec2(0.0, 0.5)) - 0.1, 0.05);
	}
	if (pattern == 1) {
		return sun + loops(r, a + 0.3*t, 7.0, 0.3, 0.18);
	}
	if (pattern == 2) {
		float dock = line(abs(r - 0.45) - 0.08, 0.035);
		return dock + line(mod(a + 0.7854, 1.5708) - 0.7854, 0.09)*step(0.2, r)*step(r, 0.68);
	}
	if (pattern == 3) {
		return line(r - 0.36 - 0.03*sin(9.0*a + 2.0*t), 0.05) + loops(r, a - 0.2*t, 9.0, 0.42, 0.17) + 0.5*line(r - 0.18, 0.05);
	}
	float b = t*0.9;
	vec2 o = 0.32*vec2(cos(b), sin(b));
	return line(length(p - o) - 0.17, 0.05) + line(length(p + o) - 0.11, 0.05) + 0.6*line(r - 0.6, 0.035);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
