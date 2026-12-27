shader_type spatial;
// Figure Skater's ground patterns: figures cut by two blades. Pattern numbers
// follow `grounds` in flyby.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Two edges crossing down the ice.
		float sway = 0.14 * sin(p.y * 6.0);
		return (line(p.x - sway, 0.03) + line(p.x + sway, 0.03)) * step(r, 0.84);
	}
	if (pattern == 1) {
		// A centered spin: one line wound tight.
		return line(fract(r * 4.0 - a / TAU) - 0.5, 0.14) * step(0.08, r) * step(r, 0.82);
	}
	if (pattern == 2) {
		// A hard stop: a sheaf of curved scrapes.
		float arc_ = length(p + vec2(0.0, 0.9));
		return line(fract(arc_ * 6.0) - 0.5, 0.16) * step(0.7, arc_) * step(abs(p.x), 0.62) * step(r, 0.84);
	}
	// A figure of three circles round the middle.
	float w = TAU / 3.0;
	float k = mod(a + w * 0.5, w) - w * 0.5;
	vec2 q = vec2(cos(k), sin(k)) * r;
	return line(length(q - vec2(0.40, 0.0)) - 0.36, 0.03) + line(r - 0.80, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
