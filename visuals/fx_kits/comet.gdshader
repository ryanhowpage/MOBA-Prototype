shader_type spatial;
// Comet's ground patterns: a nucleus with its tail bent by the way he moves.
// Pattern numbers follow `grounds` in comet.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float core = line(r - 0.15, 0.05);
	if (pattern == 0) {
		// Straight lines of drift.
		return core + line(abs(p.x) - 0.3, 0.05) * step(abs(p.y), 0.6) + line(abs(p.x) - 0.5, 0.04) * step(abs(p.y), 0.35);
	}
	if (pattern == 1) {
		return core + line(p.x * (1.4 - p.y), 0.07) * smoothstep(-0.1, 0.0, p.y) * step(p.y, 0.8);
	}
	if (pattern == 2) {
		// Broken shell: plates of ice around the nucleus.
		float plate = smoothstep(0.12, 0.2, abs(fract(a / TAU * 7.0 + 0.05 * sin(t)) - 0.5) * 2.0);
		float crack = line(r - 0.62 - 0.05 * sin(a * 9.0 + 2.0), 0.07) * plate;
		return core + crack + 0.6 * line(r - 0.4 - 0.04 * sin(a * 5.0), 0.05) * plate;
	}
	if (pattern == 3) {
		// Three tails whipped around the middle, thick at the head.
		float turn = fract((a + t * 2.6) / TAU * 3.0 + r * 0.55);
		float body = pow(max(turn, 0.00001), 2.5);
		return core + body * smoothstep(0.22, 0.4, r) * (1.0 - smoothstep(0.68, 0.8, r));
	}
	// Bow waves off a nucleus.
	float bow = abs(p.x) * 0.9 + p.y;
	return core + line(fract(bow * 2.6 - t) - 0.5, 0.16) * step(r, 0.75) * smoothstep(0.75, 0.2, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
