shader_type spatial;
// Shear's ground patterns: saw teeth and the grooves a torch cuts.
// Pattern numbers follow `grounds` in shear.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// Teeth that lean the way the blade turns.
	float tooth = fract(a * 12.0 / TAU + r * 1.2 + t * 0.5);
	float saw = line(r - 0.60 - 0.13 * tooth, 0.05);
	float kerf = line(r - 0.44, 0.035);
	if (pattern == 0) {
		return line(p.y - 0.35 * p.x, 0.07) * step(r, 0.62) + 0.7 * kerf;
	}
	if (pattern == 1) {
		float sweep = smoothstep(0.25, 1.0, fract(a / TAU + t * 0.6));
		return saw + (0.25 + 0.75 * sweep) * line(r - 0.48, 0.12) * (0.6 + 0.4 * sin(r * 70.0));
	}
	if (pattern == 2) {
		float cut = line(abs(p.x - p.y) - 0.05, 0.05) * step(r, 0.72);
		return cut + 0.8 * line(r - 0.55, 0.04) * step(0.2, abs(sin(a - 0.785)));
	}
	// Drops of melt either side of a wandering groove.
	float bend = 0.05 * sin(p.y * 13.0) + 0.03 * sin(p.y * 29.0 + 1.7);
	float groove = line(p.x - bend, 0.075) * step(abs(p.y), 0.74);
	if (pattern == 3) {
		vec2 cell = fract(vec2(p.x * 3.0 + 0.5, p.y * 4.0)) - 0.5;
		return groove + 0.7 * (1.0 - smoothstep(0.10, 0.2, length(cell))) * step(0.2, abs(p.x)) * step(r, 0.66);
	}
	float wake = line(abs(p.x) - 0.16 - 0.4 * max(0.55 - p.y, 0.0) * 0.8, 0.07) * step(abs(p.y), 0.6);
	return groove + wake;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
