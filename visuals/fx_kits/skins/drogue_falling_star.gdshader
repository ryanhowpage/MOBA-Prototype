shader_type spatial;
// Falling Star's ground patterns: tiles of a heat shield, cracks that glow, a
// ring of feathers and a crater. Numbers follow `grounds` in drogue.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/night_wings.gdshaderinc"

float tiles(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 q = abs(dot(a, a) < dot(b, b) ? a : b);
	return 1.0 - smoothstep(0.03, 0.10, 0.5 - max(dot(q, s * 0.5), q.x));
}

// Uneven cracks running out from the middle.
float cracks(float r, float a, float n) {
	float bent = a * n / 6.2831853 + 0.16 * sin(r * 11.0 + floor(a) * 1.7) + 0.09 * sin(r * 27.0);
	return line(fract(bent) - 0.5, 0.10 * (1.0 - r) + 0.02) * step(0.12, r);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return max(cracks(r, a, 7.0) * step(r, 0.8), smoothstep(0.30, 0.0, r));
	}
	if (pattern == 2) {
		vec2 q = petal(r, a, 9.0);
		return plume(q - vec2(0.0, 0.22), 0.56);
	}
	if (pattern == 3) {
		return tiles(p * 4.5) * smoothstep(0.85, 0.35, r);
	}
	if (pattern == 4) {
		// The crater: a hot floor, cracks and a rim thrown up in tiles.
		float fl = smoothstep(0.46, 0.10, r) * (0.75 + 0.25 * sin(t * 9.0 + r * 20.0));
		return max(max(fl, cracks(r, a, 11.0) * step(r, 0.78)), tiles(p * 6.0) * smoothstep(0.50, 0.62, r) * step(r, 0.80) * 0.8);
	}
	return line(r - 0.62, 0.05) + tiles(p * 5.0) * smoothstep(0.60, 0.30, r) * 0.6;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
