shader_type spatial;
// Chimney Ghost's ground patterns: brick courses, a brush and a burnt-out grate.
// Pattern numbers follow `grounds` in visuals/fx_kits/stowaway.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The mouth of a chimney from above: a square of bricks round a hole.
float flue(vec2 p, float size) {
	float d = max(abs(p.x), abs(p.y));
	float run = abs(p.x) > abs(p.y) ? p.y : p.x;
	float ring = smoothstep(0.02, 0.0, abs(d - size) - 0.07);
	float joint = smoothstep(0.012, 0.03, abs(fract(run / 0.2 + 0.5) - 0.5) * 0.2);
	return ring * joint + 0.6 * line(d - size + 0.12, 0.02);
}

float brush(vec2 p, float r, float a) {
	float n = abs(fract(a * 22.0 / TAU) - 0.5);
	return smoothstep(0.05 / max(r, 0.1), 0.0, n) * step(0.12, r) * step(r, 0.58 + 0.10 * hash(vec2(floor(a * 22.0 / TAU), 2.0))) + (1.0 - smoothstep(0.08, 0.13, r));
}

float hook(vec2 p) {
	float d = length(p - vec2(0.0, 0.05));
	return line(d - 0.4, 0.05) * smoothstep(-0.25, 0.1, p.x + p.y * 0.6);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return hook(p);
	}
	if (pattern == 1) {
		return flue(p, 0.42);
	}
	if (pattern == 2) {
		return brush(p, r, a);
	}
	if (pattern == 3) {
		return flue(p, 0.46) + (1.0 - smoothstep(0.12, 0.2, r)) * (0.7 + 0.3 * sin(t * 5.0));
	}
	if (pattern == 4) {
		return flue(p, 0.34);
	}
	if (pattern == 5) {
		return flue(p, 0.3) + line(r - 0.66, 0.04) * step(0.3, fract(a * 9.0 / TAU + t * 0.2));
	}
	return hook(p) + hook(-p);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
