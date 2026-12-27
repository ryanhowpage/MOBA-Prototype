shader_type spatial;
// Severed Thread's ground patterns: a loom of threads, seams and stitches.
// Pattern numbers follow `grounds` in visuals/fx_kits/shear.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` points on a circle, each joined to the one `skip` further on.
float web(vec2 p, float n, float skip, float big) {
	float near = cos(PI * skip / n) * big;
	float best = 0.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	for (float i = -2.0; i <= 2.0; i += 1.0) {
		float k = (floor(a * n / TAU) + 0.5 + i) * TAU / n;
		best = max(best, line(r * cos(a - k) - near, 0.014));
	}
	return best * step(r, big);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return web(p, 8.0, 3.0, 0.62) + line(r - 0.62, 0.02);
	}
	if (pattern == 1) {
		float ca = cos(t * 0.2);
		float sa = sin(t * 0.2);
		vec2 q = mat2(vec2(ca, sa), vec2(-sa, ca)) * p;
		return web(q, 12.0, 5.0, 0.78) + line(r - 0.78, 0.022) + (1.0 - smoothstep(0.05, 0.10, r));
	}
	// A seam down the middle with cross stitches.
	float seam = line(p.x, 0.022) * step(abs(p.y), 0.72);
	float k = fract(p.y * 5.0 + p.x * 0.8) - 0.5;
	float stitch = line(k, 0.13) * step(abs(p.x), 0.20) * step(abs(p.y), 0.66);
	if (pattern == 2) {
		return seam + stitch + web(p, 10.0, 4.0, 0.76) * 0.7;
	}
	if (pattern == 3) {
		return seam + stitch;
	}
	return seam + stitch + line(abs(p.x) - 0.36 - 0.05 * sin(p.y * 14.0 + t), 0.03) * step(abs(p.y), 0.60);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
