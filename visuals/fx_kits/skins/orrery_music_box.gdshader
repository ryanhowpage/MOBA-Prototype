shader_type spatial;
// Music Box Ballerina's ground patterns: lace, a pearl on its ribbon and the
// pinned drum of a music box. Pattern numbers follow `grounds` in ../orrery.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float dot_at(vec2 p, float far, float a, float size) {
	return 1.0 - smoothstep(size - 0.02, size, length(p - far * vec2(cos(a), sin(a))));
}

// A row of scallops with a hole in each, `n` of them round the circle.
float lace(float r, float a, float far, float n) {
	float s = abs(sin(a * n * 0.5));
	float edge = line(r - far - 0.05 * s, 0.022);
	float eye = line(length(vec2((fract(a / 6.2831853 * n) - 0.5) * 6.2831853 * far / n, r - far)) - 0.022, 0.016);
	return max(edge, eye);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Set Orbit: a ribbon that crosses itself, and its pearl.
		float bow = line(r - 0.42 - 0.16 * cos(a * 2.0 + 0.6), 0.05);
		float k = t * 1.8;
		return max(max(bow, lace(r, a, 0.74, 20.0)), dot_at(p, 0.42 + 0.16 * cos(k * 2.0 + 0.6), k, 0.075));
	}
	if (pattern == 2) {
		// Align: a string of pearls pulled straight.
		float g = line(p.y, 0.016) * step(r, 0.78);
		for (int i = -3; i < 4; i++) {
			g += 1.0 - smoothstep(0.055, 0.075, length(p - vec2(0.23 * float(i), 0.0)));
		}
		return max(g, lace(r, a, 0.80, 24.0) * step(0.25, abs(p.y)));
	}
	if (pattern == 3) {
		// Spin: the pinned drum turning under its comb.
		float w = a + 0.9 * t;
		float row = floor(r * 12.0);
		float pins = step(0.72, hash(vec2(floor(w * 5.1), row))) * (1.0 - smoothstep(0.12, 0.2, length(vec2(fract(w * 5.1) - 0.5, fract(r * 12.0) - 0.5))));
		return max(pins * step(0.25, r) * step(r, 0.72), max(lace(r, a - 0.4 * t, 0.76, 18.0), line(r - 0.22, 0.03)));
	}
	if (pattern == 4) {
		float g = max(lace(r, a + 0.1 * t, 0.78, 26.0), lace(r, a - 0.1 * t, 0.50, 16.0));
		for (int i = 0; i < 3; i++) {
			g = max(g, dot_at(p, 0.32, t * 1.1 + 2.0944 * float(i), 0.07));
		}
		return max(g, line(r - 0.32, 0.014));
	}
	return max(lace(r, a, 0.6, 14.0), dot_at(p, 0.4, t * 1.6, 0.08));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
