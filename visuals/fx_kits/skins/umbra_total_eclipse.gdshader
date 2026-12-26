shader_type spatial;
// Total Eclipse's ground patterns: the moon's disk over the sun, further with
// every ability. Numbers follow `grounds` in umbra.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float disk(vec2 p, float size) {
	return 1.0 - smoothstep(size - 0.02, size, length(p));
}

// Rays of the crown: long, uneven, thinner outward.
float crown(float r, float a, float from, float n) {
	float bent = a / 6.2831853 * n;
	float id = floor(bent);
	float len = 0.16 + 0.20 * hash(vec2(mod(id, n), 3.0));
	float k = clamp((r - from) / len, 0.0, 1.0);
	return step(from, r) * (1.0 - smoothstep(0.7, 1.0, abs(fract(bent) - 0.5) * 2.0 / max(1.0 - k, 0.01))) * step(k, 0.999);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return disk(p, 0.62) * (1.0 - disk(p - vec2(0.26, 0.0), 0.60));
	}
	if (pattern == 2) {
		return line(r - 0.42, 0.05) + crown(r, a, 0.44, 24.0);
	}
	if (pattern == 3) {
		return disk(p - vec2(0.0, 0.10), 0.44) * (1.0 - disk(p + vec2(0.0, 0.02), 0.42)) + line(r - 0.66, 0.03);
	}
	if (pattern == 4) {
		// Totality, seen from below: a black middle, the crown and faint bands
		// of shadow that ripple over the deck.
		float bands = smoothstep(0.55, 1.0, sin(p.x * 26.0 + sin(p.y * 7.0 + t) * 2.0 - t * 5.0)) * 0.22;
		return line(r - 0.30, 0.03) + crown(r, a + t * 0.03, 0.31, 36.0) * 0.8 + bands * step(0.36, r);
	}
	return line(r - 0.50, 0.05) + disk(p - vec2(0.30, 0.30), 0.10);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
