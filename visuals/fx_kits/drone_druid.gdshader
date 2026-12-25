shader_type spatial;
// Thrum's ground patterns: comb for the hive, thorns, paper and shell for
// his broods. Pattern numbers follow `grounds` in drone_druid.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Distance to the nearest wall of a honeycomb.
float comb(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(g.x, dot(g, s * 0.5));
}

float motif(vec2 p, float r, float a, float t) {
	float kind = float(pattern);
	float cells = line(comb(p * 3.4), 0.10) * (1.0 - smoothstep(0.55, 0.8, r));
	if (pattern == 0) {
		return cells;
	}
	if (pattern == 1) {
		// The comb turning over: three sectors, one lit after another.
		float lit = 0.35 + 0.65 * step(0.66, fract(a / TAU + t * 0.6));
		return cells * lit + line(r - 0.8, 0.04);
	}
	if (pattern <= 4) {
		// Bramble: a wavy stem with hooked thorns, tighter for W and E.
		float n = 5.0 + 2.0 * (kind - 2.0);
		float stem = r - 0.5 - 0.09 * sin(a * n + t * 0.4);
		float hook = line(fract(a / TAU * n * 2.0) - 0.5, 0.10) * smoothstep(0.0, 0.03, stem) * (1.0 - smoothstep(0.12, 0.2, stem));
		return line(stem, 0.055) + hook;
	}
	if (pattern <= 7) {
		// Hornet: torn paper layers with the way in at the middle.
		float w = r * (6.0 + kind - 5.0) + 0.5 * sin(a * 3.0 + floor(r * 6.0) * 2.0);
		return line(fract(w) - 0.5, 0.15) * smoothstep(0.18, 0.26, r) * (1.0 - smoothstep(0.7, 0.85, r)) + line(r - 0.16, 0.05);
	}
	// Carapace: overlapping plates about a seam.
	float ring = floor(r * 4.0);
	float seam = line(p.x, 0.04) * step(r, 0.75);
	float plate = line(r * 4.0 - ring - 0.75 + 0.25 * abs(sin(a * (4.0 + kind - 8.0) + ring * 1.57)), 0.14);
	return seam + plate * (1.0 - smoothstep(0.72, 0.8, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
