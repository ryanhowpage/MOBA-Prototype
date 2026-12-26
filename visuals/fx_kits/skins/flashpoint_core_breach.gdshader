shader_type spatial;
// Core Breach's ground patterns: the top of a reactor seen from above.
// Numbers follow `grounds` in flashpoint.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Round channels on a square grid, lit one after another from the middle.
float channels(vec2 p, float n, float lit) {
	vec2 c = floor(p * n + 0.5);
	vec2 f = p * n - c;
	float d = length(f);
	float at = length(c) / n + 0.12 * hash(c);
	float on = smoothstep(at, at + 0.06, lit);
	return line(d - 0.34, 0.09) * 0.55 + (1.0 - smoothstep(0.16, 0.24, d)) * on;
}

// Three blades round a hub.
float trefoil(float r, float a, float size) {
	float blade = step(abs(fract(a / 6.2831853 * 3.0) - 0.5), 0.25);
	return blade * step(size * 0.30, r) * step(r, size) + (1.0 - smoothstep(size * 0.17, size * 0.20, r));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return channels(p, 5.0, progress * 0.9 + 0.05) * step(r, 0.76);
	}
	if (pattern == 2) {
		return line(r - 0.30, 0.05) + line(r - 0.52, 0.04) + smoothstep(0.24, 0.0, r);
	}
	if (pattern == 3) {
		// Ring shields closing, each turning its own way.
		float m = 0.0;
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float turn = a / 6.2831853 * (3.0 + k) + t * (0.35 - 0.3 * k);
			m = max(m, line(r - 0.30 - 0.20 * k, 0.045) * step(0.16, fract(turn)));
		}
		return m;
	}
	if (pattern == 4) {
		// The counter: a dial of ticks fills up round the sign.
		float tick = step(0.35, fract(a / 6.2831853 * 40.0)) * step(0.66, r) * step(r, 0.75);
		float gone = step(fract(a / 6.2831853 + 0.25), progress);
		return max(trefoil(r, a, 0.40), tick * (0.35 + 0.65 * gone)) + channels(p, 7.0, progress) * step(0.45, r) * step(r, 0.63) * 0.8;
	}
	return trefoil(r, a, 0.46) * 0.8 + line(r - 0.62, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
