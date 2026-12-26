shader_type spatial;
// Clockwork Swarm's ground patterns: one gear train for each of his broods.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#include "res://visuals/fx_kits/skins/clockwork.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float beat = (floor(t * 2.0) + smoothstep(0.0, 0.3, fract(t * 2.0))) * 0.2;
	if (pattern == 0) {
		return gear(p, 0.66, 14.0, beat) + 0.6 * line(r - 0.78, 0.03);
	}
	if (pattern == 1) {
		// Three wheels turn over, one lit after another.
		float s = floor(a * 3.0 / TAU + 0.5);
		float k = s * TAU / 3.0;
		float lit = 0.45 + 0.55 * step(0.66, fract(s / 3.0 + t * 0.6));
		return gear(p - 0.44 * vec2(cos(k), sin(k)), 0.30, 8.0, beat) * lit + 0.6 * line(r - 0.8, 0.03);
	}
	int brood = pattern == 4 ? 0 : pattern == 7 ? 1 : pattern == 10 ? 2 : (pattern == 2 || pattern == 3) ? 0 : (pattern == 5 || pattern == 6) ? 1 : 2;
	// Bees have round wheels with many teeth, wasps thin ones like saws, beetles
	// broad ones in pairs.
	float g;
	if (brood == 0) {
		float k = floor(a * 6.0 / TAU + 0.5) * TAU / 6.0;
		g = gear(p, 0.30, 10.0, beat) + 0.8 * gear(p - 0.55 * vec2(cos(k), sin(k)), 0.19, 7.0, -beat);
	} else if (brood == 1) {
		g = line(r - 0.52 - 0.13 * fract(a * 14.0 / TAU + t * 0.5), 0.045) + 0.7 * line(r - 0.36, 0.03) + 0.7 * line(sin(a * 1.5 - t) * r, 0.04) * step(r, 0.34);
	} else {
		vec2 q = vec2(abs(p.x) - 0.30, p.y);
		g = gear(q, 0.34, 8.0, beat) + 0.7 * line(p.x, 0.03) * step(abs(p.y), 0.62);
	}
	return g;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
