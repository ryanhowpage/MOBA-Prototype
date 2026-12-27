shader_type spatial;
// Redshift's ground patterns: circles of light that bunch up on one side,
// the way waves do ahead of something fast.
// Pattern numbers follow `grounds` in redshift.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// Each ring's center lags further behind the last one's.
	float shift = pattern == 1 ? 0.12 : 0.2;
	float waves = 0.0;
	for (int i = 0; i < 4; i++) {
		float size = 0.16 + 0.17 * float(i);
		waves += line(length(p + vec2(0.0, shift * (float(i) - 1.5) * 0.9)) - size, 0.04) * (1.0 - 0.15 * float(i));
	}
	if (pattern == 0) {
		return waves;
	}
	if (pattern == 1) {
		return waves*step(0.0, p.y) + line(abs(p.x) - 0.3, 0.05)*step(p.y, 0.0)*step(-0.65, p.y);
	}
	if (pattern == 2) {
		float two = min(abs(length(p - vec2(0.3, 0.0)) - 0.24), abs(length(p + vec2(0.3, 0.0)) - 0.24));
		return line(two, 0.05) + line(p.y, 0.035)*step(abs(p.x), 0.12);
	}
	if (pattern == 3) {
		float fall = fract(r*2.4 + t*0.5);
		return line(fall - 0.5, 0.12)*step(0.12, r)*step(r, 0.78) + line(r - 0.08, 0.05);
	}
	if (pattern == 4) {
		return waves*step(0.0, p.x) + 0.5*waves*step(p.x, 0.0)*step(0.5, fract(a*3.0));
	}
	return pattern == 5 ? waves*step(0.5, fract(a*2.5)) : line(r - 0.3 - 0.1*sin(a*2.0 + t), 0.05) + line(r - 0.6, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
