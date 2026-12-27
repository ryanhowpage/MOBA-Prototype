shader_type spatial;
// Kessler's ground patterns: a shard's orbit, a crater, a belt of debris, a
// cleared orbit and a chain of collisions. Pattern numbers follow `grounds` in
// kessler.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Broken bits along a circle `at` out, `n` of them, going round.
float bits(float r, float a, float at, float n, float go) {
	float s = a / 6.2831853 * n + go;
	float long = 0.25 + 0.5 * hash(vec2(floor(s), n));
	return line(r - at - 0.04 * (hash(vec2(floor(s), 3.0)) - 0.5), 0.045) * step(fract(s), long);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		float e = length(vec2(p.x * 0.8 + p.y * 0.6, (p.y * 0.8 - p.x * 0.6) * 1.9));
		return line(e - 0.7, 0.05) + line(r - 0.2, 0.05);
	}
	if (pattern == 1) {
		// Scars thrown out of the middle, and the ring they came from.
		float s = floor(a / 6.2831853 * 19.0);
		float from = 0.30 + 0.10 * hash(vec2(s, 1.0));
		float upto = 0.50 + 0.34 * hash(vec2(s, 7.0));
		float scar = line(fract(a / 6.2831853 * 19.0) - 0.5, 0.26) * step(from, r) * step(r, upto);
		return scar + line(r - 0.26 - 0.03 * sin(a * 7.0), 0.05);
	}
	if (pattern == 2) {
		return bits(r, a, 0.36, 9.0, -t * 0.5) + bits(r, a, 0.56, 14.0, -t * 0.4) + bits(r, a, 0.74, 19.0, -t * 0.3);
	}
	if (pattern == 3) {
		return line(r - 0.62, 0.06) + bits(r, a, 0.40, 8.0, t * 0.8);
	}
	// Three hits joined by their paths.
	float hits = 0.0;
	for (int i = 0; i < 3; i++) {
		float g = float(i) * 2.0944 + 0.4;
		vec2 at = 0.5 * vec2(cos(g), sin(g));
		hits += line(length(p - at) - 0.14, 0.05);
	}
	float side = abs(mod(a - 0.4 - 1.0472, 2.0944) - 1.0472);
	return hits + line(r * cos(1.0472 - side) - 0.25, 0.035) * step(r, 0.5);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
