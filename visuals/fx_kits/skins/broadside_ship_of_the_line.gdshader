shader_type spatial;
// Ship Of The Line's ground patterns: a boat from above, gun ports to both
// sides, a coil of rope, a wake and a chart of waves. Pattern numbers follow
// `grounds` in broadside.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float slab(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(0.0, 0.03, max(d.x, d.y));
}

// Rows of waves going up the pattern.
float waves(vec2 p, float rows, float t) {
	float v = p.y * rows + 0.22 * sin(p.x * 11.0) + t;
	return line(fract(v) - 0.5, 0.13);
}

float motif(vec2 p, float r, float a, float t) {
	float ripple = line(fract(r * 3.5 - t * 0.35) - 0.5, 0.10) * smoothstep(0.80, 0.35, r) * 0.4;
	if (pattern == 0) {
		float side = 0.34 * (1.0 - p.y * p.y / 0.42);
		float hull = line(abs(p.x) - max(side, 0.0), 0.05) * step(abs(p.y), 0.64);
		return hull + line(p.x, 0.03) * step(abs(p.y), 0.60) + line(p.y - 0.1, 0.035) * step(abs(p.x), side) + ripple;
	}
	if (pattern == 1) {
		vec2 q = vec2(abs(p.x), p.y);
		float port = slab(vec2(q.x - 0.34, abs(fract(q.y * 2.6) - 0.5) - 0.0), vec2(0.07, 0.22)) * step(abs(p.y), 0.58);
		float gun = slab(vec2(q.x - 0.56, abs(fract(q.y * 2.6) - 0.5)), vec2(0.17, 0.09)) * step(abs(p.y), 0.58);
		return clamp(port + gun + line(q.x - 0.24, 0.035) * step(abs(p.y), 0.62), 0.0, 1.0);
	}
	if (pattern == 2) {
		float coil = fract(r * 4.0 - a / 6.2831853 + t * 0.3);
		return line(coil - 0.5, 0.20) * step(r, 0.80) * step(0.18, r) * (0.65 + 0.35 * sin(a * 24.0 + r * 40.0));
	}
	if (pattern == 3) {
		// A wake, spreading from the bow.
		float v = abs(p.y) - 0.42 * (p.x + 0.7);
		return (line(v, 0.05) + line(v + 0.16, 0.04) * 0.7 + line(v + 0.32, 0.035) * 0.5) * step(-0.7, p.x) * step(p.x, 0.72);
	}
	return waves(p, 3.4, t * 0.8) * step(r, 0.82) + line(r - 0.86, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
