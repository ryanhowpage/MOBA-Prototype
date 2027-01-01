shader_type spatial;
// Broadside's ground patterns: shells in a rack, gun ports and range tables.
// Pattern numbers follow `grounds` in broadside.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float slab(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return 1.0 - smoothstep(0.0, 0.03, max(d.x, d.y));
}

// A shell seen from the side, nose toward +y.
float shell(vec2 p, float s) {
	float body = slab(p, vec2(0.32, 0.55) * s);
	float nose = (1.0 - smoothstep(0.0, 0.03, abs(p.x) - (0.32 * s) * (1.0 - (p.y / s - 0.55) / 0.5))) * step(0.55 * s, p.y) * step(p.y, 1.05 * s);
	return max(body, nose);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Five shells in a row.
		float m = 0.0;
		for (int i = 0; i < 5; i++) {
			m = max(m, shell(vec2(p.x - (float(i) - 2.0) * 0.27, -p.y), 0.26));
		}
		return m * step(r, 0.86);
	}
	if (pattern == 1) {
		// Gun ports to the left and right, nothing ahead.
		float side = slab(vec2(abs(p.x) - 0.5, p.y), vec2(0.3, 0.09)) + slab(vec2(abs(p.x) - 0.24, p.y), vec2(0.04, 0.26));
		float run = line(fract(abs(p.x) * 3.0 - t * 2.0) - 0.5, 0.2) * step(abs(p.y), 0.32) * step(0.2, abs(p.y));
		return clamp(side + 0.4 * run * step(r, 0.8), 0.0, 1.0);
	}
	if (pattern == 2) {
		// A rack going round.
		float seg = a / 6.2831853 * 6.0 + t * 0.5;
		vec2 q = vec2((fract(seg) - 0.5) * 0.9, r - 0.52);
		return shell(q, 0.2) + line(r - 0.28, 0.03) + 0.5 * line(r - 0.8, 0.03);
	}
	if (pattern == 3) {
		// Two scrapes across the deck.
		float scrape = slab(vec2(p.x, abs(p.y) - 0.18), vec2(0.72, 0.05));
		return scrape * (0.55 + 0.45 * hash(floor(p * 26.0)));
	}
	// A firing table: rows walking up, a mark at each crossing.
	float rows = fract(-p.y * 3.0 - t * 1.5);
	float bar = line(rows - 0.5, 0.12) * step(abs(p.x), 0.5);
	float marks = line(abs(p.x) - 0.5, 0.03) * step(abs(p.y), 0.66);
	return (bar + marks) * step(r, 0.84);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
