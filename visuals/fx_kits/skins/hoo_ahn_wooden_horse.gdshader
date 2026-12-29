shader_type spatial;
// The Wooden Horse's ground patterns: nails, a gate that opens, horseshoes,
// boards broken in three rings, a gate with its bolt, a rope, anchors and
// jars. Pattern numbers follow `grounds` in visuals/fx_kits/hoo_ahn.gd.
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

// A plank wall seen from the front: boards with dark gaps.
float boards(vec2 p, float wide) {
	return smoothstep(0.03, 0.06, 0.5 - abs(fract(p.x / wide) - 0.5));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Nails scattered head to point.
		vec2 q = p * 4.0;
		vec2 cell = floor(q);
		float turn = hash(cell) * TURN;
		vec2 at = fract(q) - 0.5;
		at = vec2(at.x * cos(turn) - at.y * sin(turn), at.x * sin(turn) + at.y * cos(turn));
		float nail = max(slab(at, vec2(0.035, 0.3)), slab(at - vec2(0.0, 0.3), vec2(0.12, 0.04)));
		return nail * step(hash(cell + 3.1), 0.8) * step(r, 0.86);
	}
	if (pattern == 1) {
		// A gate whose two leaves swing open and shut.
		float open = 0.10 + 0.16 * (0.5 + 0.5 * sin(t * 2.0));
		float x = abs(p.x);
		float leaf = step(open, x) * step(x, 0.60) * step(abs(p.y), 0.52);
		float bars = max(line(abs(p.y) - 0.34, 0.05), line(x - open - 0.03, 0.05));
		return leaf * max(0.45 * boards(p, 0.15), bars) + line(max(x - 0.62, abs(p.y) - 0.56), 0.04) * step(-0.05, max(x - 0.62, abs(p.y) - 0.56));
	}
	if (pattern == 2) {
		// Horseshoes, two and two.
		float back = p.y + t * 0.5;
		float row = floor(back * 2.2);
		vec2 q = vec2(abs(p.x) - 0.34 - mod(row, 2.0) * 0.18, (fract(back * 2.2) - 0.5) / 2.2);
		return line(length(q * vec2(1.0, 0.85)) - 0.13, 0.045) * step(-0.09, q.y) * step(r, 0.86);
	}
	if (pattern == 3) {
		// Three rings of broken boards.
		float rings = cracked(r, a, inner, 0.06, 10.0) + cracked(r, a + 0.4, middle, 0.05, 16.0) + 0.8 * cracked(r, a + 0.9, 0.95, 0.03, 24.0);
		float ring = r < inner ? 0.0 : r < middle ? 1.0 : 2.0;
		float many = 14.0 + 10.0 * ring;
		float gap = abs(fract(a / TURN * many + ring * 0.3) - 0.5) * r * TURN / many;
		float seam = (1.0 - smoothstep(0.008, 0.022, gap)) * step(hash(vec2(floor(a / TURN * many + ring * 0.3), ring)), 0.72);
		return clamp(rings + 0.7 * seam * step(0.08, r), 0.0, 1.0);
	}
	if (pattern == 4) {
		// The gate is shut and its bolt slides home.
		float close = 0.10 * abs(sin(t * 2.0));
		float x = abs(p.x);
		float frame = line(max(x - 0.56, abs(p.y) - 0.62), 0.045);
		float leaves = line(x - close, 0.03) * step(abs(p.y), 0.6);
		float bolt = slab(p - vec2(close * 1.5, 0.0), vec2(0.42, 0.07));
		return max(max(frame, leaves), bolt);
	}
	if (pattern == 5) {
		// A rope laid in a ring, with a pulley at each quarter.
		float strand = 0.5 + 0.5 * sin(a * 40.0 + (r - 0.72) * 60.0 + t);
		float rope = line(r - 0.72, 0.07) * mix(0.45, 1.0, strand);
		float quarter = (floor(a / TURN * 4.0) + 0.5) * TURN / 4.0;
		float wheel = length(p - vec2(cos(quarter), sin(quarter)) * 0.72);
		return max(rope * step(0.16, wheel), max(line(wheel - 0.14, 0.03), dot_at(p - vec2(cos(quarter), sin(quarter)) * 0.72, 0.05)));
	}
	if (pattern == 6) {
		// Four anchors at the ends of four ropes.
		vec2 q = abs(p);
		float along = (q.x + q.y) * 0.7071;
		float off = abs(q.x - q.y) * 0.7071;
		float rope = line(off, 0.03) * step(0.14, along) * step(along, 0.62) * step(0.4, fract(along * 14.0));
		float shank = line(off, 0.035) * step(0.56, along) * step(along, 0.80);
		float arms = line(length(vec2(off, along - 0.62)) - 0.19, 0.045) * step(0.66, along);
		return max(max(rope, shank), arms);
	}
	// Three jars side by side.
	vec2 q = vec2(p.x - clamp(floor(p.x / 0.40 + 0.5), -1.0, 1.0) * 0.40, p.y);
	float belly = 0.15 - 0.5 * pow(abs(q.y - 0.05), 2.0) - 0.10 * step(q.y, -0.26);
	return max(step(abs(q.x), belly) * step(abs(q.y), 0.38) * smoothstep(0.02, 0.05, abs(q.y - 0.02)), slab(q + vec2(0.0, 0.40), vec2(0.10, 0.03)));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
