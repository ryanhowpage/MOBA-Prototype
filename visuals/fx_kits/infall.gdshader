shader_type spatial;
// Infall's ground patterns: her disc, the torn strip, a melted clock, a landing
// that pulls the floor in, and the ring. Pattern numbers follow `grounds` in
// infall.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Bands of gas, brighter on one side.
		float side = 0.55 + 0.45 * sin(a + t);
		return (line(sin(r * 26.0 + 1.5 * sin(a * 2.0 - t)), 0.5) * side) * smoothstep(0.35, 0.45, r);
	}
	if (pattern == 1) {
		// Rags blown round the outside.
		float s = fract(a / 6.2831853 * 9.0 + 0.8 * r - 0.3 * t);
		return line(s - 0.5, 0.34) * smoothstep(0.55 - 0.3 * s, 0.75, r) + line(r - 0.82, 0.04);
	}
	if (pattern == 2) {
		// Twelve hour marks, running where the face has gone soft.
		float sag = 0.16 * max(0.0, sin(a - 0.6)) * r;
		float h = abs(fract(a / 6.2831853 * 12.0) - 0.5);
		return line(h - 0.5, 0.10) * smoothstep(0.58, 0.62, r - sag) * (1.0 - smoothstep(0.76, 0.80, r - sag)) + line(r - 0.50 - sag, 0.03);
	}
	if (pattern == 3) {
		// The floor drawn into the middle in steps.
		float k = fract(r * 4.0 + 0.6 * t);
		return line(k - 0.5, 0.20) * smoothstep(0.12, 0.3, r) * (0.45 + 0.55 * step(0.5, fract(a / 6.2831853 * 8.0 + r * 0.7)));
	}
	return line(r - 0.90, 0.03) + line(r - 0.84, 0.015) * step(0.3, fract(a / 6.2831853 * 40.0));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
