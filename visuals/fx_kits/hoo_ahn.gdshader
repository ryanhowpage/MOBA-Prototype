shader_type spatial;
// Hoo-Ahn's ground patterns: shot, turning arrows, footprints, cracked rings
// and gun marks. Pattern numbers follow `grounds` in hoo_ahn.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Groundbreaker: where its center and middle rings end, as shares of it all.
uniform float inner = 0.364;
uniform float middle = 0.682;

const float TURN = 6.2831853;

float slab(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(0.0, 0.03, max(d.x, d.y));
}

float dot_at(vec2 p, float size) {
	return 1.0 - smoothstep(size, size + 0.03, length(p));
}

// One ring that broke into plates: a jagged edge with cracks running through.
float cracked(float r, float a, float at, float wide, float plates) {
	float cell = floor(a / TURN * plates);
	float edge = at + (hash(vec2(cell, plates)) - 0.5) * wide * 1.4;
	float gap = abs(fract(a / TURN * plates) - 0.5) * 2.0;
	return line(r - edge, wide) * smoothstep(1.0, 0.86, gap);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Buckshot: loose balls, thinning toward the edge.
		vec2 q = p * 5.0;
		vec2 cell = floor(q);
		vec2 off = vec2(hash(cell), hash(cell + 7.3)) - 0.5;
		return dot_at(fract(q) - 0.5 - off * 0.5, 0.13) * step(hash(cell + 3.1), 1.05 - r * 0.6) * step(r, 0.86);
	}
	if (pattern == 1) {
		// Unfold: two arrows turning round a barrel seen from its mouth.
		float around = fract(a / TURN * 2.0 + t * 0.35);
		float shaft = line(r - 0.64, 0.06) * step(around, 0.66);
		float head = step(0.6, around) * step(around, 0.84) * (1.0 - smoothstep(0.0, 0.03, abs(r - 0.64) - (0.84 - around) * 0.75));
		return max(max(shaft, head), max(line(r - 0.34, 0.07), line(r - 0.17, 0.03)));
	}
	if (pattern == 2) {
		// Keep Walking: round prints of four feet, two and two.
		float back = p.y + t * 0.5;
		float row = floor(back * 2.4);
		float shift = mod(row, 2.0) * 0.16;
		vec2 q = vec2(abs(p.x) - 0.36 - shift, (fract(back * 2.4) - 0.5) / 2.4);
		float print = line(length(q) - 0.11, 0.035) + dot_at(q, 0.035);
		return print * step(r, 0.86);
	}
	if (pattern == 3) {
		// Groundbreaker: the three rings it breaks the deck in.
		float rings = cracked(r, a, inner, 0.05, 9.0) + cracked(r, a + 0.4, middle, 0.04, 15.0) + 0.8 * cracked(r, a + 0.9, 0.95, 0.03, 23.0);
		float spoke = a / TURN * 11.0 + (hash(vec2(floor(r * 9.0), 2.0)) - 0.5) * 0.35;
		float crack = line(abs(fract(spoke) - 0.5) * r, 0.018) * step(hash(vec2(floor(spoke), floor(r * 4.0))), 1.1 - r * 0.7);
		return clamp(rings + crack, 0.0, 1.0);
	}
	if (pattern == 4) {
		// Last Call: a gun sight closing in.
		float close = 0.74 - 0.12 * abs(sin(t * 2.0));
		float ring = line(r - close, 0.035) * step(0.12, abs(fract(a / TURN * 4.0 + 0.5) - 0.5));
		float cross = max(slab(vec2(p.x, abs(p.y) - 0.55), vec2(0.015, 0.25)), slab(vec2(abs(p.x) - 0.55, p.y), vec2(0.25, 0.015)));
		return max(max(ring, cross), dot_at(p, 0.05));
	}
	if (pattern == 5) {
		// Sights Up: a range arc with its scale.
		float ticks = step(abs(fract(a / TURN * 36.0) - 0.5), 0.14) * step(0.62, r) * step(r, 0.78);
		float tall = step(abs(fract(a / TURN * 9.0) - 0.5), 0.05) * step(0.5, r) * step(r, 0.78);
		return max(max(ticks, tall), line(r - 0.8, 0.035));
	}
	if (pattern == 6) {
		// No Retreat: four feet driven in, with the deck split at each.
		vec2 q = abs(p) - 0.46;
		float foot = line(length(q) - 0.17, 0.05) + dot_at(q, 0.08);
		float split = line(q.x - q.y, 0.025) * step(0.17, length(q)) * step(length(q), 0.34 + 0.1 * hash(floor(p * 3.0)));
		return clamp(foot + split, 0.0, 1.0);
	}
	// Three shells side by side, nose up.
	vec2 q = vec2(p.x - clamp(floor(p.x / 0.36 + 0.5), -1.0, 1.0) * 0.36, p.y);
	float nose = 0.13 * clamp((q.y + 0.52) / 0.3, 0.0, 1.0);
	return max(slab(q - vec2(0.0, 0.14), vec2(0.13, 0.32)), step(abs(q.x), nose) * step(-0.52, q.y) * step(q.y, -0.15));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
