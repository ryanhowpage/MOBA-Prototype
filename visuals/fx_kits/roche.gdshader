shader_type spatial;
// Roche's ground patterns: a tithe drawn in, a fracture, a swell, a bind and
// the tidal limit of a broken moon. Pattern numbers follow `grounds` in roche.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return line(r - 0.3 - 0.4 * fract(-t * 0.6), 0.07) + line(r - 0.24, 0.05);
	}
	if (pattern == 1) {
		// One long crack with short ones off it.
		float zig = 0.10 * (abs(fract(p.y * 2.3) - 0.5) * 4.0 - 1.0);
		float main_ = line(p.x - zig, 0.05);
		float s = floor(p.y * 5.0);
		float off = abs(p.x - zig) - 0.9 * abs(fract(p.y * 5.0) - 0.3);
		return main_ + line(off, 0.06) * step(abs(p.x - zig), 0.12 + 0.2 * hash(vec2(s, 2.0)));
	}
	if (pattern == 2) {
		return line(r - 0.42 - 0.05 * sin(9.0 * a + 2.0 * t), 0.06) + line(r - 0.68 - 0.04 * sin(13.0 * a - 2.0 * t), 0.05);
	}
	if (pattern == 3) {
		float ea = length(p - vec2(0.33, 0.0)) - 0.32;
		float eb = length(p + vec2(0.33, 0.0)) - 0.32;
		return min(line(ea, 0.055) + line(eb, 0.055), 1.0);
	}
	// Swells run in, bunching up toward the middle, over a ring of rubble.
	float wave = 0.03 * sin(11.0 * a + t) + 0.02 * sin(23.0 * a - 1.7 * t);
	float swells = smoothstep(0.80, 1.0, sin(20.0 * pow(max(r, 0.0001), 0.7) + 2.2 * t + wave * 40.0));
	float s = a / 6.2831853 * 46.0 + t * 0.12;
	float rubble = line(r - 0.74 - 0.05 * (hash(vec2(floor(s), 5.0)) - 0.5), 0.02) * step(fract(s), 0.5);
	return 0.30 * swells * smoothstep(0.10, 0.3, r) * (1.0 - smoothstep(0.6, 0.86, r)) + 0.6 * rubble;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
