shader_type spatial;
// Mimic's ground patterns: a pressed coin, an open lid spilling light, teeth
// that shut, a toothed trap and a bitten coin. Pattern numbers follow
// `grounds` in visuals/fx_kits/compactor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float coins(vec2 p, float r, float a, float n, float at, float size) {
	float k = (floor(a / TAU * n) + 0.5) * TAU / n;
	float d = length(p - vec2(cos(k), sin(k)) * at);
	return line(d - size, 0.035) + 0.5 * (1.0 - smoothstep(size * 0.4, size * 0.55, d));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return line(r - 0.52, 0.05) + line(r - 0.40, 0.03) + 0.7 * step(max(abs(p.x), abs(p.y)), 0.15);
	}
	if (pattern == 1) {
		return coins(p, r, a + t * 0.4, 9.0, 0.66, 0.13) + line(r - 0.42, 0.05);
	}
	if (pattern == 2) {
		float shut = 0.40 * abs(sin(t * 1.6));
		float teeth = abs(fract(p.y * 4.0) - 0.5) * 0.44;
		float q = abs(p.x) - shut - teeth;
		return (line(q, 0.06) + 0.35 * smoothstep(0.0, 0.02, q) * (1.0 - smoothstep(0.10, 0.24, q))) * step(r, 0.86);
	}
	if (pattern == 3) {
		vec2 q = abs(p);
		float box = max(q.x, q.y);
		float side = q.x > q.y ? p.y : p.x;
		float bite = 0.66 - 0.20 * abs(fract(side * 4.0) * 2.0 - 1.0);
		return line(box - bite, 0.06) + line(box - 0.74, 0.04);
	}
	float edge = 0.60 - 0.16 * smoothstep(0.2, 0.0, abs(length(p - vec2(0.42, 0.42)) - 0.26)) * step(0.0, p.x + p.y);
	return line(r - edge, 0.06) + 0.6 * coins(p, r, a - t * 0.3, 5.0, 0.28, 0.09);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
