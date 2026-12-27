shader_type spatial;
// Moon Hunter's ground patterns: phases of the moon, petals and stars.
// Pattern numbers follow `grounds` in visuals/fx_kits/vesper.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A crescent `r` wide at `c`, lit on the side `way` points to.
float moon(vec2 p, float r, vec2 way, float full) {
	float disc = 1.0 - smoothstep(r - 0.03, r, length(p));
	float bite = 1.0 - smoothstep(r * 0.9 - 0.03, r * 0.9, length(p + way * r * mix(0.45, 2.0, full)));
	return disc * (1.0 - bite);
}

vec2 wheel(vec2 p, float a) {
	return vec2(cos(a) * p.x - sin(a) * p.y, sin(a) * p.x + cos(a) * p.y);
}

// `n` moons on a circle, from thin to full and back.
float phases(vec2 p, float a, float n, float at, float size) {
	float k = floor(a / 6.2831853 * n + 0.5);
	vec2 q = wheel(p, -k / n * 6.2831853) - vec2(at, 0.0);
	float full = 1.0 - abs(mod(k, n) / n * 2.0 - 1.0);
	return moon(q, size, vec2(0.0, 1.0), full);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return phases(p, a, 3.0, 0.46, 0.17) + 0.6 * line(r - 0.70, 0.02);
	}
	if (pattern == 1) {
		return phases(p, a, 8.0, 0.60, 0.10) + line(r - 0.40, 0.025) + 0.5 * line(r - 0.78, 0.02);
	}
	if (pattern == 2) {
		// A moonflower drawn on the deck, its petals filling as light runs out.
		float leaf = abs(cos(a * 3.0));
		float rim = 0.30 + 0.46 * pow(leaf, 0.7);
		float vein = line(sin(a * 3.0) * r, 0.03) * step(r, rim) * step(0.2, r);
		float run = 0.35 + 0.65 * step(0.6, fract(r * 3.0 - t * 1.2));
		return line(r - rim, 0.03) + 0.6 * vein * run;
	}
	if (pattern == 3) {
		// The hounds' tracks: two arcs chase each other.
		float s = fract(a / 6.2831853 * 2.0 - t * 0.55);
		return line(r - 0.62, 0.05) * s * s + 0.5 * line(r - 0.36, 0.02);
	}
	return moon(p, 0.40, vec2(0.0), 1.0) * (0.35 + 0.25 * step(0.09, length(p - vec2(0.12, 0.1)))) + line(r - 0.47, 0.025) + phases(p, a, 12.0, 0.68, 0.075);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
