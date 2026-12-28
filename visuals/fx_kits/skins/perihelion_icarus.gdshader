shader_type spatial;
// Icarus's ground patterns: spread wings, a round of feathers, running wax.
// Pattern numbers follow `grounds` in visuals/fx_kits/perihelion.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// One feather from the middle outward: a long oval with a quill.
float feathers(float r, float a, float n, float from, float to) {
	float k = (fract(a * n / TAU) - 0.5) * TAU / n * r;
	float u = clamp((r - from) / (to - from), 0.0, 1.0);
	float wide = 0.40 * TAU / n * to * pow(max(u * (1.0 - u) * 4.0, 0.0001), 0.6);
	return (line(abs(k) - wide, 0.018) + 0.6 * line(k, 0.012) + 0.25 * step(abs(k), wide)) * step(from, r) * step(r, to);
}

// Two wings opened to the left and the right.
float wings(vec2 p, float r) {
	float a = atan(p.y + 0.12, abs(p.x));
	float on = smoothstep(-0.55, -0.45, a) * smoothstep(1.0, 0.9, a);
	return feathers(length(p + vec2(0.0, 0.12)), a, 26.0, 0.18, 0.62 + 0.12 * cos(a * 2.0)) * on;
}

float motif(vec2 p, float r, float a, float t) {
	float disc = 1.0 - smoothstep(0.10, 0.17, r);
	if (pattern == 0) {
		return disc + feathers(r, a, 8.0, 0.22, 0.62);
	}
	if (pattern == 1) {
		return disc + wings(p, r) + 0.6 * line(r - 0.74, 0.03);
	}
	if (pattern == 2) {
		// The sun's edge, and wax run off it.
		float run = 0.10 * pow(abs(sin(a * 5.0)), 6.0) + 0.05 * pow(abs(sin(a * 8.0 + 1.0)), 4.0);
		return line(r - 0.60 - run, 0.05) + feathers(r, a + t * 0.1, 12.0, 0.18, 0.54);
	}
	if (pattern == 3) {
		return disc + wings(vec2(p.x, -p.y), r);
	}
	return disc + feathers(r, a - t * 0.2, 16.0, 0.42, 0.74) + line(r - 0.36, 0.035);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
