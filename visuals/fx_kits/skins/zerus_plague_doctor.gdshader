shader_type spatial;
// Plague Doctor's ground patterns: a sick cloud over the deck, and a circle
// drawn in chalk. Pattern numbers follow `grounds` in ../zerus.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float drift(vec2 p, float r, float turn, float size) {
	float k = turn + r * 1.8;
	vec2 q = vec2(cos(k) * p.x - sin(k) * p.y, sin(k) * p.x + cos(k) * p.y) * size;
	return noise(q) * 0.65 + noise(q * 2.3 + 4.0) * 0.35;
}

// Chalk skips over the deck's grain.
float chalk(vec2 p) {
	return 0.55 + 0.45 * smoothstep(0.30, 0.55, noise(p * 46.0));
}

// What spilled: a splash with fingers.
float splash(float r, float a, float size) {
	return smoothstep(0.03, -0.02, r - size * (0.72 + 0.28 * noise(vec2(a * 2.4 + 9.0, 3.0))));
}

// One of the old signs, `k` picks which, in a unit square.
float sign_at(vec2 q, float k) {
	float ring = line(length(q - vec2(0.0, 0.12)) - 0.26, 0.09);
	float stem = line(q.x, 0.09) * step(q.y, -0.10) * step(-0.48, q.y);
	float bar = line(q.y + 0.30, 0.09) * step(abs(q.x), 0.22);
	float tri = line(max(abs(q.x) * 0.9 + q.y * 0.5, -q.y) - 0.22, 0.09);
	if (k < 1.0) {
		return max(ring, max(stem, bar));
	}
	if (k < 2.0) {
		return max(tri, line(q.y + 0.02, 0.07) * step(abs(q.x), 0.2));
	}
	if (k < 3.0) {
		return max(line(length(q) - 0.30, 0.09), 1.0 - smoothstep(0.06, 0.1, length(q)));
	}
	return max(tri, stem);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return smoothstep(0.55, 0.8, drift(p, r, t * 0.4, 4.0)) * (1.0 - r);
	}
	if (pattern == 1) {
		float cloud = smoothstep(0.38, 0.85, drift(p, r, t * 0.35, 3.2)) * 0.8 * (1.0 - 0.4 * smoothstep(0.6, 0.85, r));
		return max(cloud, splash(r, a, 0.34) * 0.9);
	}
	if (pattern == 2) {
		// Only the band hits, so only the band is drawn on (radius 1 is its outer edge).
		float lines = max(line(r - 0.725, 0.022), line(r - 0.865, 0.026));
		float n = 20.0;
		float cell = (a / 6.2831853 + 0.5) * n + t * 0.05;
		vec2 q = vec2((fract(cell) - 0.5) * 6.2831853 * 0.79 / n, r - 0.795) / 0.115;
		float signs = sign_at(q, floor(mod(floor(cell) * 1.7, 4.0))) * step(abs(r - 0.795), 0.06);
		float smoke = step(0.71, r) * 0.32 * smoothstep(0.35, 0.8, noise(vec2(a * 6.0 + t * 0.9, r * 12.0 - t * 0.6)));
		return max(max(lines, signs) * chalk(p), smoke);
	}
	if (pattern == 3) {
		return smoothstep(0.5, 0.75, drift(p, r * 2.4, -t * 2.5, 3.0)) * smoothstep(0.1, 0.3, r);
	}
	if (pattern == 4) {
		return line(r - 0.3, 0.05) + line(r - 0.5, 0.03);
	}
	if (pattern == 5) {
		return smoothstep(0.5, 0.75, noise(vec2(p.x * 2.0 - t * 3.0, p.y * 9.0))) * step(abs(p.y), 0.5);
	}
	if (pattern == 6) {
		return max(splash(r, a, 0.62), splash(r, a + 2.0, 0.3)) * (0.5 + 0.5 * smoothstep(0.4, 0.6, noise(p * 7.0 + t)));
	}
	return line(r - 0.45, 0.04) + line(r - 0.6, 0.02) + smoothstep(0.5, 0.8, drift(p, r, t, 4.0)) * step(r, 0.45);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
