shader_type spatial;
// Deep Field's ground patterns: a beam full of stars, an opening iris, worlds
// on their rings, a floor open on the night, a telescope's sight, a ring of
// stars, star trails and three stars in a row. Pattern numbers follow
// `grounds` in visuals/fx_kits/hoo_ahn.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Groundbreaker: where its center and middle rings end, as shares of it all.
uniform float inner = 0.364;
uniform float middle = 0.682;

// Which form of the skin (1 to 3): what the night in the floor holds.
uniform int grown = 1;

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

// A four-pointed star, `s` from its middle to a point.
float star(vec2 p, float s) {
	vec2 q = abs(p) / s;
	return 1.0 - smoothstep(0.75, 1.0, sqrt(q.x) + sqrt(q.y));
}

// Loose stars, one to a cell.
float field(vec2 p, float many, float share) {
	vec2 q = p * many;
	vec2 cell = floor(q);
	vec2 off = (vec2(hash(cell), hash(cell + 7.3)) - 0.5) * 0.5;
	return star(fract(q) - 0.5 - off, 0.18 + 0.22 * hash(cell + 1.7)) * step(hash(cell + 3.1), share);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		float ray = 1.0 - smoothstep(0.02, 0.05, abs(fract(a / TURN * 8.0) - 0.5) * r);
		return max(field(p, 3.6, 0.8), 0.5 * ray * step(0.2, r)) * step(r, 0.86);
	}
	if (pattern == 1) {
		// Six blades of an iris, opening and shutting.
		float open = 0.24 + 0.14 * sin(t * 2.0);
		float blade = fract(a / TURN * 6.0) - 0.5;
		float edge = line(blade * r * 1.05 - (r - open) * 0.42, 0.04) * step(open, r) * step(r, 0.72);
		return max(edge, max(line(r - 0.74, 0.05), star(p, open * 0.95)));
	}
	if (pattern == 2) {
		float all = 0.0;
		for (int i = 0; i < 3; i++) {
			float ring = 0.30 + 0.24 * float(i);
			float turn = t * (0.9 - 0.2 * float(i)) + float(i) * 2.2;
			vec2 at = vec2(cos(turn), sin(turn)) * ring;
			all = max(all, max(0.7 * line(r - ring, 0.025) * step(0.1, length(p - at)), dot_at(p - at, 0.05 + 0.015 * float(i))));
		}
		return max(all, star(p, 0.18));
	}
	if (pattern == 3) {
		// Groundbreaker: three rings of night sky.
		float rings = line(r - inner, 0.022) + line(r - middle, 0.018) + 0.8 * line(r - 0.95, 0.014);
		float ring = r < inner ? 0.0 : r < middle ? 1.0 : 2.0;
		float turn = t * (0.10 - 0.05 * ring);
		vec2 q = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
		float sky = field(q, 9.0 + 3.0 * ring, 0.45) + 0.6 * field(q + 3.7, 17.0, 0.35);
		if (grown == 2) {
			// The lines of a chart: circles and hours.
			float hours = 1.0 - smoothstep(0.004, 0.012, abs(fract(atan(q.y, q.x) / TURN * 12.0) - 0.5) * r * TURN / 12.0);
			sky += 0.45 * hours * step(inner * 0.5, r) + 0.35 * line(r - (inner + middle) * 0.5, 0.008);
		}
		if (grown == 3) {
			// Arms of light wind out through all three.
			float arm = 0.5 + 0.5 * cos(atan(q.y, q.x) * 2.0 - log(r + 0.05) * 5.0);
			sky += 0.55 * pow(arm, 5.0) * smoothstep(1.0, 0.5, r);
		}
		return clamp(rings + sky * step(r, 0.96), 0.0, 1.0);
	}
	if (pattern == 4) {
		// Down the telescope: a ring, four fine hairs, and the star in it.
		float close = 0.74 - 0.10 * abs(sin(t * 2.0));
		float hairs = max(slab(vec2(p.x, abs(p.y) - 0.52), vec2(0.012, 0.2)), slab(vec2(abs(p.x) - 0.52, p.y), vec2(0.2, 0.012)));
		return max(max(line(r - close, 0.03), 0.6 * line(r - close * 0.82, 0.012)), max(hairs, star(p, 0.34)));
	}
	if (pattern == 5) {
		float all = line(r - 0.8, 0.03);
		float n = 12.0;
		float k = (floor(a / TURN * n) + 0.5) * TURN / n;
		return max(all, star(p - vec2(cos(k), sin(k)) * 0.62, 0.10 + 0.05 * hash(vec2(k, 1.0))));
	}
	if (pattern == 6) {
		// Star trails round a still point.
		float row = floor(r * 9.0);
		float from = hash(vec2(row, 5.0)) + t * 0.06;
		float arc = step(fract(a / TURN * (1.0 + mod(row, 2.0)) + from), 0.34 + 0.3 * hash(vec2(row, 9.0)));
		return max(line(fract(r * 9.0) - 0.5, 0.22) * arc * step(0.16, r) * step(r, 0.88), star(p, 0.13));
	}
	// Three stars in a row, the way hunters look for them.
	float k = clamp(floor(p.x / 0.36 + 0.5), -1.0, 1.0);
	return max(star(p - vec2(k * 0.36, -k * 0.12), 0.2), slab(vec2(p.x, p.y + p.x * 0.33), vec2(0.36, 0.008)) * 0.6);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
