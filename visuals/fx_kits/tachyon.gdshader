shader_type spatial;
// Tachyon's ground patterns: clocks that run the wrong way. Pattern numbers
// follow `grounds` in tachyon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float ticks(float r, float a, float n, float from, float to) {
	return smoothstep(0.90, 0.97, cos(a * n)) * smoothstep(from - 0.01, from + 0.01, r) * (1.0 - smoothstep(to - 0.01, to + 0.01, r));
}

float hand(vec2 p, float b, float len, float wide) {
	vec2 d = vec2(cos(b), sin(b));
	float along = dot(p, d);
	return line(abs(dot(p, vec2(-d.y, d.x))), wide * (1.0 - 0.7 * clamp(along / len, 0.0, 1.0))) * step(0.0, along) * step(along, len);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Echo Round: the same ring, twice.
		return line(length(p - vec2(0.12, 0.0)) - 0.5, 0.045) + 0.6 * line(length(p + vec2(0.12, 0.0)) - 0.5, 0.03);
	}
	if (pattern == 2) {
		// Lead Shot: the face of a clock whose hand comes round to twelve as
		// the shot lands.
		float to = -1.5708 - 6.2831853 * (1.0 - progress);
		float swept = step(fract((a + 1.5708) / 6.2831853), progress);
		return ticks(r, a, 12.0, 0.58, 0.72) + 0.7 * line(r - 0.52, 0.02) + hand(p, to, 0.5, 0.05) + 0.22 * swept * step(r, 0.52) + (1.0 - smoothstep(0.05, 0.07, r));
	}
	if (pattern == 3) {
		// Step Back: arrows pointing where she was.
		float v = fract((p.y + abs(p.x) * 0.8) * 2.6 + t);
		return smoothstep(0.55, 0.62, v) * (1.0 - smoothstep(0.86, 0.93, v)) * step(abs(p.x), 0.4) * step(abs(p.y), 0.72);
	}
	if (pattern == 4) {
		// Causality Loop: a figure of eight with its hours running backward.
		float c = cos(a);
		float eight = line(r * r - 0.62 * abs(2.0 * c * c - 1.0) * step(0.0, 2.0 * c * c - 1.0), 0.07);
		return eight + ticks(r, a + 0.5 * t, 24.0, 0.74, 0.8);
	}
	return ticks(r, a, 12.0, 0.45, 0.62) + line(r - 0.66, 0.025);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
