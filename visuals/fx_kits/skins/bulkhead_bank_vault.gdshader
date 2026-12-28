shader_type spatial;
// Bank Vault's ground patterns: a vault door's dial, wheel, bolts and floor safes.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/clockwork.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// The dial every door has, its numbers clicking round one at a time.
	float click = floor(t * 3.0) + smoothstep(0.7, 1.0, fract(t * 3.0));
	float at = a * 40.0 / TAU + click;
	float tick_ = line(fract(at) - 0.5, 0.16) * step(mod(floor(at), 5.0) < 0.5 ? 0.62 : 0.70, r) * step(r, 0.78);
	if (pattern == 0) {
		return tick_ + line(r - 0.58, 0.05);
	}
	if (pattern == 1) {
		// Twelve bolts run out to the rim.
		float k = fract(a * 12.0 / TAU) - 0.5;
		float bolt = step(abs(k) * r, 0.055) * step(0.30, r) * step(r, 0.34 + 0.40 * progress);
		return bolt + line(r - 0.28, 0.05) + 0.6 * line(sin(a * 2.5) * r, 0.05) * step(r, 0.26);
	}
	if (pattern == 2) {
		return tick_ + line(sin(a * 2.5 - t * 0.8) * r, 0.055) * step(r, 0.46) + line(r - 0.48, 0.07) + (1.0 - smoothstep(0.1, 0.16, r));
	}
	if (pattern == 3) {
		// Seven floor safes, each with a little wheel of its own.
		float k = floor(a * 7.0 / TAU + 0.5) * TAU / 7.0;
		vec2 q = p - 0.56 * vec2(cos(k), sin(k));
		float d = length(q);
		return line(d - 0.16, 0.04) + 0.7 * line(d - 0.08, 0.03) + 0.7 * line(sin(atan(q.y, q.x) * 1.5 + t) * d, 0.03) * step(d, 0.08) + 0.5 * line(r - 0.24, 0.035);
	}
	return tick_ + 0.8 * line(r - 0.6, 0.02) + 0.5 * line(sin(a * 2.5 + t * 0.7) * r, 0.05) * step(r, 0.4) + 0.8 * line(r - 0.42, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
