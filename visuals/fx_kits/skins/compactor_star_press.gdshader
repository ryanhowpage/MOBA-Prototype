shader_type spatial;
// Star Press' ground patterns: a star pressed in a square, threads running
// in, two edges closing on a star, four plates and a ring of small stars.
// Pattern numbers follow `grounds` in visuals/fx_kits/compactor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A four-pointed star of light, `s` from its middle to a point.
float star(vec2 p, float s) {
	vec2 q = abs(p) / s;
	return 1.0 - smoothstep(0.75, 1.0, sqrt(q.x) + sqrt(q.y));
}

float motif(vec2 p, float r, float a, float t) {
	vec2 q = abs(p);
	float box = max(q.x, q.y);
	if (pattern == 0) {
		return star(p, 0.46) + line(box - 0.52, 0.05);
	}
	if (pattern == 1) {
		// Threads, with light running in along them.
		float thread = 1.0 - smoothstep(0.02, 0.06, abs(fract(a / TAU * 10.0) - 0.5) * r);
		float run = 0.35 + 0.65 * smoothstep(0.6, 1.0, fract(r * 1.6 + t * 1.4));
		return star(p, 0.34) + thread * run * step(0.26, r) * step(r, 0.80);
	}
	if (pattern == 2) {
		float shut = 0.12 + 0.36 * abs(sin(t * 1.6));
		return line(q.x - shut, 0.05) * step(q.y, 0.7) + line(q.x - shut - 0.08, 0.02) * step(q.y, 0.6) + star(p, 0.10 + shut * 0.7);
	}
	if (pattern == 3) {
		float in_ = 0.10 * fract(t * 0.9);
		float plate = line(box - 0.68 + in_, 0.09) * step(min(q.x, q.y), 0.42);
		return plate + star(p, 0.40) + line(q.x + q.y - 0.52, 0.03);
	}
	float n = 6.0;
	float k = (floor((a + t * 0.4) / TAU * n) + 0.5) * TAU / n - t * 0.4;
	return star(p - vec2(cos(k), sin(k)) * 0.58, 0.17) + line(r - 0.36, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
