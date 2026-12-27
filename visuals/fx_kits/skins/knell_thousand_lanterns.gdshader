shader_type spatial;
// Thousand Lanterns' ground patterns: rings on still water with small lights
// afloat on them. Pattern numbers follow `grounds` in knell.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// `n` lights on the circle `at`, `s` big, that drift round and bob.
float lights(float r, float a, float t, float n, float at, float s) {
	float u = (a + 0.12 * t) / 6.2831853 * n;
	float id = floor(u);
	vec2 q = vec2((fract(u) - 0.5) * at * 6.2831853 / n, r - at - 0.012 * sin(t * 2.0 + id * 2.3));
	float d = length(q * vec2(1.25, 1.0)) / s;
	return (1.0 - smoothstep(0.55, 0.8, d)) + 0.45 * exp(-d * d * 0.7);
}

float water(float r, float a, float t, float rings) {
	float wave = 0.012 * sin(a * 9.0 + t * 1.6) + 0.008 * sin(a * 17.0 - t * 2.1);
	return line(fract((r + wave) * rings - 0.45 * t) - 0.5, 0.10) * smoothstep(0.08, 0.3, r);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return water(r, a, t, 3.0) * 0.6 + lights(r, a, t, 3.0, 0.58, 0.10);
	}
	if (pattern == 1) {
		return water(r, a, t, 5.0) * 0.55 + lights(r, a, t, 14.0, 0.82, 0.035) + lights(r, -a, t, 9.0, 0.52, 0.028);
	}
	if (pattern == 2) {
		return lights(r, a, t, 8.0, 0.72, 0.055) + water(r, a, t, 3.0) * 0.35;
	}
	if (pattern == 3) {
		return lights(r, a, t * 6.0, 5.0, 0.66, 0.09) + line(r - 0.66, 0.02);
	}
	return water(r, a, t, 4.0) * 0.7 + lights(r, a, t, 12.0, 0.78, 0.05) + lights(r, -a, t, 6.0, 0.42, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
