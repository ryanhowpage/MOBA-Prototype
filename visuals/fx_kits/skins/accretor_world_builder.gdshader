shader_type spatial;
// World Builder's ground patterns: craters, tide lines and orbits.
// Pattern numbers follow `grounds` in accretor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A crater at `c`, `size` wide: its lip and two rays thrown out of it.
float crater(vec2 p, vec2 c, float size) {
	vec2 q = p - c;
	float d = length(q);
	float lip = line(d - size, 0.035) + 0.5 * line(d - size * 0.55, 0.03);
	float rays = line(sin(3.5 * atan(q.y, q.x)), 0.16) * step(size * 1.12, d) * step(d, size * 1.5);
	return lip + 0.6 * rays;
}

float motif(vec2 p, float r, float a, float t) {
	float inside = step(r, 0.84);
	if (pattern == 0 || pattern == 5 || pattern == 6) {
		// Two orbits and the moon on each.
		vec2 one = vec2(cos(t * 0.9), sin(t * 0.9)) * 0.34;
		vec2 two = vec2(cos(-t * 0.6 + 2.0), sin(-t * 0.6 + 2.0)) * 0.62;
		return 0.6 * line(r - 0.34, 0.025) + 0.6 * line(r - 0.62, 0.025) + (1.0 - smoothstep(0.07, 0.1, length(p - one))) + (1.0 - smoothstep(0.09, 0.12, length(p - two)));
	}
	if (pattern == 1) {
		// Tide lines running in.
		float wave = r + 0.03 * sin(a * 9.0 + t) + 0.02 * sin(a * 17.0 - t * 1.4);
		return line(fract(wave * 4.0 + t * 0.8) - 0.5, 0.16) * inside * smoothstep(0.12, 0.3, r);
	}
	if (pattern == 2) {
		// Plates of crust fitted together.
		float row = floor(r * 4.0);
		float s = fract(a / 6.2831853 * (5.0 + 4.0 * row) + 0.37 * row);
		return max(line(fract(r * 4.0) - 0.5, 0.13), line(s - 0.5, 0.05)) * step(0.2, r) * inside;
	}
	if (pattern == 3) {
		return (crater(p, vec2(0.0, 0.05), 0.4) + crater(p, vec2(-0.45, -0.45), 0.13) + crater(p, vec2(0.5, 0.42), 0.12)) * inside;
	}
	float g = crater(p, vec2(0.0), 0.34);
	for (int i = 0; i < 5; i++) {
		float at = 6.2831853 * (float(i) + 0.25) / 5.0;
		g += crater(p, vec2(sin(at), cos(at)) * 0.62, 0.13);
	}
	return g * inside;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
