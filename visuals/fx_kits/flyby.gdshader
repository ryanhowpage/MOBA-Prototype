shader_type spatial;
// Flyby's ground patterns: bent light, three burn stages, a retro burn and
// an orbit left behind. Pattern numbers follow `grounds` in flyby.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Straight lines of light, bent apart round the middle.
		float bent = abs(p.x) - 0.16 * exp(-p.y * p.y * 7.0);
		return (line(bent - 0.10, 0.045) + line(bent - 0.34, 0.035) * 0.7) * step(r, 0.84) + line(r - 0.13, 0.035);
	}
	if (pattern == 1) {
		// Three stages, each wider than the last.
		float s = 0.0;
		for (int i = 0; i < 3; i++) {
			float f = float(i);
			s += line(p.y + 0.42 - f * 0.40 + abs(p.x) * 0.45, 0.06) * step(abs(p.x), 0.24 + f * 0.16);
		}
		return s;
	}
	if (pattern == 2) {
		// A burn fanning out ahead of two nozzles.
		float fan = abs(atan(p.x, p.y + 0.62));
		return line(fract(fan * 4.2) - 0.5, 0.20) * step(fan, 0.62) * smoothstep(-0.55, -0.1, p.y) * step(r, 0.84)
				+ line(length(vec2(abs(p.x) - 0.15, p.y + 0.58)) - 0.09, 0.04);
	}
	// A round orbit that opens into the way out.
	float turn = fract(a / TAU - t * 0.25);
	return line(r - 0.30 - 0.48 * turn * turn, 0.05) * (0.35 + 0.65 * turn) + line(r - 0.10, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
