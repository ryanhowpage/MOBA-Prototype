shader_type spatial;
// Before The Bell's ground patterns: a finish line and the clock over it.
// Numbers follow `grounds` in tachyon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Two rows of checkers from `from` to `to`, `count` squares round.
float checkers(float r, float a, float from, float to, float count) {
	float row = floor((r - from) / (to - from) * 2.0);
	float on = step(from, r) * step(r, to);
	return on * mod(floor(a / 6.2831853 * count + 200.0) + row, 2.0);
}

float ticks(float r, float a, float from, float to, float count) {
	float off = abs(fract(a / 6.2831853 * count + 0.5) - 0.5) / count * 6.2831853 * r;
	return (1.0 - smoothstep(0.012, 0.022, off)) * step(from, r) * step(r, to);
}

float hand(float r, float a, float at, float long) {
	float d = mod(a - at + 3.14159265, 6.2831853) - 3.14159265;
	return (1.0 - smoothstep(0.015, 0.03, abs(d) * r)) * step(r, long);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return checkers(r, a, 0.46, 0.64, 24.0) + hand(r, a, -1.57, 0.4);
	}
	if (pattern == 1) {
		return checkers(r, a, 0.52, 0.72, 28.0) + ticks(r, a, 0.36, 0.48, 12.0);
	}
	if (pattern == 2) {
		// Lead Shot: the clock runs the whole time, one lap a second.
		return ticks(r, a, 0.54, 0.7, 12.0) + hand(r, a, t * 6.2831853 - 1.57, 0.62) + line(r - 0.08, 0.05);
	}
	if (pattern == 3) {
		// Step Back: lanes.
		return line(abs(p.y) - 0.18, 0.02) * step(r, 0.72) + line(abs(p.y) - 0.42, 0.02) * step(r, 0.72) + step(abs(p.x), 0.09) * mod(floor(p.x / 0.09 + 20.0) + floor(p.y / 0.09 + 20.0), 2.0) * step(r, 0.7);
	}
	float lap = fract(-t * 0.5 + a / 6.2831853);
	return checkers(r, a, 0.58, 0.76, 32.0) * (0.45 + 0.55 * lap) + line(r - 0.5, 0.025) + ticks(r, a, 0.3, 0.42, 12.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
