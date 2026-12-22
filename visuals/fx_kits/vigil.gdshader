shader_type spatial;
// Vigil's ground patterns: hull seams with glass growing out of them.
// Pattern numbers follow `grounds` in vigil.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// Facets: a ring of long gems, points out.
	float n = pattern == 4 ? 9.0 : 6.0;
	float s = abs(fract(a / 6.2831853 * n + 0.5) - 0.5) * 6.2831853 / n;
	vec2 q = r * vec2(cos(s), sin(s));
	float gem = abs(q.y) * 3.0 + abs(q.x - 0.5) - 0.24;
	float facets = line(gem, 0.045) + 0.35 * smoothstep(0.0, -0.05, gem) * (0.7 + 0.3 * sin(t * 3.0));
	if (pattern == 0) {
		return facets;
	}
	if (pattern == 1) {
		// A chevron of plate shoved forward, in torn deck.
		float v = p.y + abs(p.x) * 0.7;
		return (line(v - 0.25, 0.05) + line(v + 0.1, 0.05)) * step(r, 0.78) + facets * step(0.45, r);
	}
	if (pattern == 2) {
		return line(fract(r * 4.0 - t * 0.4) - 0.5, 0.12) * step(0.2, r) * step(r, 0.8);
	}
	if (pattern == 3) {
		return line(p.x + 0.12 * sin(p.y * 9.0), 0.05) * step(r, 0.8);
	}
	return facets + line(r - 0.2, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
