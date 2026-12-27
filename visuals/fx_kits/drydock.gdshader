shader_type spatial;
// Drydock's ground patterns: a yard's floor markings, bolt holes and seams.
// Pattern numbers follow `grounds` in drydock.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Distance to a hexagon's edge, 1 at its flats when size is 1.
float hexa(vec2 p) {
	vec2 q = abs(p);
	return max(q.x * 0.866 + q.y * 0.5, q.y);
}

float motif(vec2 p, float r, float a, float t) {
	float bolts = 1.0 - smoothstep(0.05, 0.085, length(vec2((fract(a * 8.0 / TAU) - 0.5) * r * TAU / 8.0, r - 0.66)));
	float head = line(hexa(p) - 0.26, 0.045);
	if (pattern == 0) {
		float plus = max(line(p.x, 0.07) * step(abs(p.y), 0.24), line(p.y, 0.07) * step(abs(p.x), 0.24));
		return plus + 0.8 * line(r - 0.5, 0.04) * step(0.3, abs(sin(a * 2.0)));
	}
	if (pattern == 1) {
		return line(hexa(p) - 0.42, 0.06) + line(r - 0.2, 0.05);
	}
	if (pattern == 2) {
		float bars = line(abs(p.y) - 0.3, 0.05) + line(fract(p.x * 2.5) - 0.5, 0.09) * step(abs(p.y), 0.3);
		return bars * step(abs(p.x), 0.72);
	}
	if (pattern == 3) {
		// Two half rings about to close.
		float gap = smoothstep(0.12, 0.2, abs(sin(a)));
		return line(r - 0.58, 0.07) * gap + head + 0.8 * bolts;
	}
	float slip = line(abs(p.x) - 0.24, 0.035) * step(abs(p.y), 0.5);
	return bolts + slip + line(r - 0.76, 0.03) + 0.6 * line(p.y - 0.5 * sign(p.y), 0.035) * step(abs(p.x), 0.24);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
