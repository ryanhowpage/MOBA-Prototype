shader_type spatial;
// Pickle King's ground patterns: brine with bubbles in it, pickle slices, and a
// crown seen from above. Numbers follow `grounds` in goobler_pickle_king.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

const float PIE = 3.14159265;

// Bubbles that grow and pop.
float bubbles(vec2 p, float t, float size) {
	float sum = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 g = p * size + float(k) * 3.3 + vec2(0.0, t * 0.12);
		vec2 c = floor(g);
		float h = hash(c + float(k) * 9.0);
		float u = fract(t * 0.5 + h * 5.0);
		vec2 d = fract(g) - 0.5 - 0.25 * (vec2(hash(c + 2.0), hash(c + 5.0)) - 0.5);
		sum += line(length(d) - 0.30 * u, 0.05) * smoothstep(1.0, 0.8, u) * step(0.35, h);
	}
	return sum;
}

// One slice of pickle: a crinkled rim, a pale middle and its seeds.
float slice(vec2 q) {
	float r = length(q);
	float a = atan(q.y, q.x);
	float rim = 0.90 + 0.05 * cos(a * 18.0);
	float body = 0.35 * step(r, rim);
	float seeds = smoothstep(0.10, 0.05, length(vec2((fract(a / (2.0 * PIE) * 9.0) - 0.5) * r * 0.7, (r - 0.48) * 0.55)));
	return body + line(r - rim + 0.06, 0.08) + 0.8 * seeds + 0.6 * line(r - 0.24, 0.05);
}

// Five points round a band.
float crown(float r, float a, float n, float at) {
	float saw = abs(fract(a / (2.0 * PIE) * n) - 0.5) * 2.0;
	return line(r - at, 0.035) + line(r - at - 0.24 * (1.0 - saw), 0.045) + smoothstep(0.06, 0.03, length(vec2((saw) * r * PIE / n, r - at - 0.28)));
}

float motif(vec2 p, float r, float a, float t) {
	float turn = t * 0.4;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	if (pattern == 0) {
		return slice(q / 0.62) + 0.6 * bubbles(p, t, 6.0);
	}
	if (pattern == 1) {
		return crown(r, a + turn, 7.0, 0.42) + bubbles(p, t, 6.0) * 0.6;
	}
	if (pattern == 2) {
		return line(r - 0.70, 0.05) + line(r - 0.56, 0.03) + bubbles(p, t, 5.0) * step(r, 0.68);
	}
	if (pattern == 3) {
		// A ring of slices round a crown.
		float n = 8.0;
		float b = (fract((a + turn) / (2.0 * PIE) * n) - 0.5) * 2.0 * PIE / n;
		vec2 c = vec2(cos(b) * r - 0.68, sin(b) * r) / 0.20;
		return slice(c) * step(length(c), 1.0) + crown(r, a, 5.0, 0.18) + 0.5 * bubbles(p, t, 7.0);
	}
	return crown(r, a + turn, 5.0, 0.36);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
