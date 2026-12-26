shader_type spatial;
// Oathkeeper's ground patterns: ruled lines like a page, and a compass star
// with a sword's point. Pattern numbers follow `grounds` in vigil.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A star of `n` long points, `reach` out, `wide` across at the middle.
float star(float r, float a, float n, float reach, float wide) {
	float slice = 6.2831853 / n;
	float b = abs(mod(a, slice) - slice * 0.5);
	b = slice * 0.5 - b;
	vec2 q = vec2(sin(b), cos(b)) * r;
	return 1.0 - smoothstep(0.0, 0.02, q.x - wide * clamp(1.0 - q.y / reach, 0.0, 1.0));
}

// A line of writing too small to read: words as dashes along the ring `at`.
float ruled(float r, float a, float at, float t) {
	float u = a / 6.2831853 * 22.0 * at * 2.0 + t * 0.4;
	float word = step(0.22 + 0.25 * hash(vec2(floor(u), floor(at * 40.0))), fract(u));
	return line(r - at, 0.035) * word;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return max(star(r, a, 4.0, 0.62, 0.10), ruled(r, a, 0.72, t));
	}
	if (pattern == 1) {
		// Lines that run ahead of her.
		float v = p.y + abs(p.x) * 0.7;
		return (line(v - 0.25, 0.05) + line(v, 0.05) + line(v + 0.25, 0.05)) * step(r, 0.78);
	}
	if (pattern == 2) {
		return ruled(r, a, 0.36, t) + ruled(r, a, 0.54, -t) + ruled(r, a, 0.72, t);
	}
	if (pattern == 3) {
		return line(p.x, 0.04) * step(r, 0.8) + star(r, a, 4.0, 0.4, 0.08);
	}
	return max(star(r, a + 0.785, 8.0, 0.50, 0.06), star(r, a, 4.0, 0.68, 0.11)) + ruled(r, a, 0.76, t) + 0.5 * line(r - 0.70, 0.02);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
