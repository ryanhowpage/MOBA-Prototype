shader_type spatial;
// Equinox's ground patterns: day and night in equal measure. Pattern numbers
// follow `grounds` in equinox.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Two cuts crossing.
		return line(p.x - p.y, 0.06) * step(r, 0.75) + line(p.x + p.y, 0.06) * step(r, 0.75);
	}
	if (pattern == 2) {
		// Two half moons, back to back.
		float half_ = step(0.07, abs(p.x));
		return half_ * (1.0 - smoothstep(0.62, 0.65, r)) * smoothstep(0.38, 0.42, length(vec2(abs(p.x) - 0.02, p.y)));
	}
	if (pattern == 3) {
		// Two strides, side by side.
		return line(abs(p.x) - 0.25, 0.09) * step(abs(p.y), 0.62) * step(0.3, fract(p.y * 3.0));
	}
	if (pattern == 4) {
		// A balance seen from above: beam, pivot and two pans.
		return line(p.y, 0.035) * step(abs(p.x), 0.62) + line(length(p - vec2(0.62, 0.0)) - 0.2, 0.04) + line(length(p + vec2(0.62, 0.0)) - 0.2, 0.04) + (1.0 - smoothstep(0.05, 0.09, r));
	}
	return line(r - 0.6, 0.05) + line(p.y, 0.03) * step(r, 0.6);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
