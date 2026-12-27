shader_type spatial;
// Wane's ground patterns: the night sky under the deck, and star charts.
// Pattern numbers follow `grounds` in wane.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#define KIT_PAINT

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float stars(vec2 p, float n, float t) {
	vec2 c = floor(p * n);
	vec2 f = fract(p * n) - 0.5;
	float on = step(0.72, hash(c));
	return on * smoothstep(0.24, 0.0, length(f - (vec2(hash(c + 3.0), hash(c + 8.0)) - 0.5) * 0.5)) * (0.55 + 0.45 * sin(t * 3.0 + hash(c) * 40.0));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Deep dark: paint() puts the sky in it.
		return 0.9;
	}
	if (pattern == 2) {
		// A star's eight points, long and short.
		float k = abs(mod(a + 0.3927, 0.7854) - 0.3927);
		float len = mod(floor((a + 0.3927) / 0.7854), 2.0) < 0.5 ? 0.78 : 0.5;
		return (1.0 - smoothstep(0.0, 0.05, sin(k) * r - 0.05 * (1.0 - r / len))) * step(r, len) + 0.5 * line(r - 0.6, 0.02);
	}
	float hand = line(sin(a - t) * r, 0.03) * step(0.0, cos(a - t)) * step(r, 0.6);
	return line(r - 0.62, 0.03) + (pattern == 3 ? hand : 0.0) + stars(p, 5.0, t);
}

vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 1) {
		return col;
	}
	vec2 p = vec2(cos(a), sin(a)) * r;
	// The arms of a galaxy, slowly turning.
	float wave = 0.5 + 0.5 * cos(2.0 * a + 7.0 * r - t * 0.7);
	float arm = wave * wave * smoothstep(0.9, 0.1, r);
	float cloud = soft(p * 3.0 + t * 0.1) * soft(p * 7.0 - t * 0.15);
	return vec3(0.03, 0.012, 0.08) + color.rgb * (arm * (0.4 + cloud) + cloud * 0.6) + vec3(0.95, 0.92, 1.0) * (stars(p, 9.0, t) + 0.6 * stars(p + 0.3, 15.0, t)) * 1.3;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
