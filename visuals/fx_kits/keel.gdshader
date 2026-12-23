shader_type spatial;
// Keel's ground patterns: a cable eye, winch, paired hulls, anchor and pennants.
// Pattern numbers follow `grounds` in keel.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float eye = line(r - 0.23, 0.045);
	float sweep = line(r - 0.68, 0.04) * smoothstep(-0.4, 0.2, cos(2.0*a - t));
	if (pattern == 0) {
		return eye + line(length(vec2(abs(p.x) - 0.31, p.y * 1.45)) - 0.35, 0.06);
	}
	if (pattern == 1) {
		return eye + line(sin(2.0*a + 8.0*r - 3.0*t), 0.34) * smoothstep(0.22, 0.45, r);
	}
	if (pattern == 2) {
		return sweep + line(abs(p.x) + p.y*p.y - 0.48, 0.07) * step(abs(p.y), 0.61);
	}
	if (pattern == 3) {
		float shank = line(p.x, 0.085) * step(abs(p.y - 0.13), 0.5);
		float stock = line(p.y + 0.23, 0.09) * step(abs(p.x), 0.38);
		float loop = line(length(p + vec2(0.0, 0.50)) - 0.14, 0.075);
		float flukes = line(r - 0.63, 0.10) * smoothstep(0.06, 0.16, p.y);
		float barb = line(abs(p.x) + 0.72*p.y - 0.69, 0.10) * step(0.38, abs(p.x)) * step(0.09, p.y);
		return max(max(loop, stock), max(shank, max(flukes, barb)));
	}
	return eye + sweep + line(r - 0.49 - 0.13*cos(5.0*a + t), 0.055);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
