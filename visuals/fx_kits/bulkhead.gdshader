shader_type spatial;
// Bulkhead's ground patterns: door panels, a hatch wheel and leaking seams.
// Pattern numbers follow `grounds` in bulkhead.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return max(d.x, d.y);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return line(box(p, vec2(0.42, 0.5)), 0.06) + 0.7 * line(p.y - p.x * 0.8, 0.09) * step(box(p, vec2(0.36, 0.44)), 0.0);
	}
	if (pattern == 1) {
		// Panels round the rim with diagonal hazard stripes.
		float seg = fract(a * 8.0 / TAU);
		float edge = line(r - 0.74, 0.03) + line(r - 0.5, 0.03);
		float stripe = step(0.5, fract(seg * 3.0 + r * 4.0)) * step(0.5, r) * step(r, 0.74);
		return (edge + 0.75 * stripe) * step(0.05, seg) * step(seg, 0.95);
	}
	if (pattern == 2) {
		float spoke = line(sin(a * 1.5 + t * 0.6) * r, 0.055) * step(r, 0.52);
		return spoke + line(r - 0.56, 0.08) + (1.0 - smoothstep(0.1, 0.18, r));
	}
	if (pattern == 3) {
		// Seven split seams, each venting.
		float k = floor(a * 7.0 / TAU + 0.5) * TAU / 7.0;
		vec2 q = p - 0.52 * vec2(cos(k), sin(k));
		float puff = fract(t * 0.7 + k);
		return line(box(q, vec2(0.10, 0.03)), 0.05) + 0.6 * line(length(q) - 0.2 * puff, 0.04) * (1.0 - puff) + 0.5 * line(r - 0.24, 0.035);
	}
	float swirl = fract(a * 5.0 / TAU + r * 0.9 - t * 0.6);
	return 0.8 * smoothstep(0.62, 0.8, swirl) * (1.0 - smoothstep(0.86, 0.95, swirl)) * smoothstep(0.2, 0.45, r) * step(r, 0.78) + 0.8 * line(r - 0.2, 0.04);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
