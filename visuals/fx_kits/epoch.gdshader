shader_type spatial;
// Epoch's ground patterns: clock faces and the wheels behind them.
// Pattern numbers follow `grounds` in epoch.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float ticks(float r, float a, float n, float wide, float from, float to) {
	return step(abs(fract(a / 6.2831853 * n + 0.5) - 0.5), wide) * step(from, r) * step(r, to);
}

// A toothed wheel around `c`.
float wheel(vec2 p, vec2 c, float size, float teeth, float turn) {
	vec2 q = p - c;
	float d = length(q);
	float edge = size + 0.03 * step(0.5, fract((atan(q.y, q.x) + turn) / 6.2831853 * teeth));
	return line(d - edge, 0.03) + 0.6 * line(d - size * 0.4, 0.03);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return wheel(p, vec2(0.0), 0.5, 12.0, t);
	}
	if (pattern == 1) {
		// The works under the dial.
		float w = wheel(p, vec2(0.0), 0.26, 10.0, t * 2.0) + wheel(p, vec2(0.36, 0.2), 0.17, 8.0, -t * 2.5)
				+ wheel(p, vec2(-0.3, 0.3), 0.18, 8.0, -t * 2.5) + wheel(p, vec2(-0.1, -0.42), 0.18, 8.0, -t * 2.5);
		return 0.55 * w + 0.8 * ticks(r, a, 60.0, 0.1, 0.62, 0.68);
	}
	if (pattern == 2) {
		return line(r - 0.6, 0.035) * step(0.35, abs(a + 1.0)) + ticks(r, a, 12.0, 0.08, 0.4, 0.56);
	}
	if (pattern == 3) {
		return line(r - 0.7, 0.03) + ticks(r, a, 12.0, 0.09, 0.5, 0.68) + ticks(r, a, 60.0, 0.1, 0.62, 0.68);
	}
	return line(fract(r * 3.5 - t * 1.5) - 0.5, 0.16) * step(r, 0.8);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
