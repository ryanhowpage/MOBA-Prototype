shader_type spatial;
// Moon Rabbit's ground patterns: the days of the moon in a ring round a full
// one. Pattern numbers follow `grounds` in ../parsec.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A moon `size` wide at `c`, with a bite out of it: 0 is full, 1 is thin.
float moon(vec2 p, vec2 c, float size, float bite, float side) {
	float disc = 1.0 - smoothstep(size - 0.02, size, length(p - c));
	float cut = 1.0 - smoothstep(size - 0.02, size, length(p - c - vec2(side * size * (2.1 - 1.6 * bite), 0.0)));
	return disc * (1.0 - cut);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Ram: three crescents, one ahead of the other.
		return max(max(moon(p, vec2(0.0, 0.35), 0.22, 0.8, 1.0), moon(p, vec2(0.0, 0.0), 0.18, 0.8, 1.0)), moon(p, vec2(0.0, -0.32), 0.14, 0.8, 1.0));
	}
	float n = pattern == 3 ? 12.0 : 8.0;
	float turn = pattern == 3 ? 0.12 * t : 0.25 * t;
	float s = 6.2831853 / n;
	float b = a + turn;
	float k = floor(b / s + 0.5);
	float day = mod(k, n) / n;
	float far = pattern == 3 ? 0.64 : 0.6;
	b -= k * s;
	vec2 q = r * vec2(sin(b), cos(b)) - vec2(0.0, far);
	float ring = moon(q, vec2(0.0), pattern == 3 ? 0.085 : 0.1, abs(2.0 * day - 1.0), day < 0.5 ? 1.0 : -1.0);
	float full = line(r - 0.24, 0.03) + 0.35 * (1.0 - smoothstep(0.22, 0.24, r));
	// The craters of the full moon in the middle.
	full -= 0.3 * (1.0 - smoothstep(0.05, 0.07, length(p - vec2(-0.08, 0.05)))) + 0.3 * (1.0 - smoothstep(0.035, 0.05, length(p - vec2(0.1, -0.08))));
	if (pattern == 3) {
		return ring + full + 0.7 * line(r - 0.24 - 0.55 * fract(-t * 0.45), 0.02) + line(r - 0.76, 0.012) + line(r - 0.52, 0.012);
	}
	return ring + (pattern == 1 ? full : line(r - 0.36, 0.025));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
