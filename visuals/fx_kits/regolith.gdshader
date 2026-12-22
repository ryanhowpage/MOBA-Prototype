shader_type spatial;
// Regolith's ground patterns: survey cuts, strata and a bore hole's spiral.
// Pattern numbers follow `grounds` in regolith.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	// Rough strata: rings broken up like a cut rock face.
	float rough = 0.035 * sin(a * 5.0) + 0.022 * sin(a * 11.0 + 1.3);
	float strata = line(fract((r + rough) * 5.0) - 0.5, 0.16) * step(r, 0.74);
	if (pattern == 0) {
		float vein = line(p.y - 0.18 * sin(p.x * 7.0), 0.06);
		return vein * step(r, 0.66) + 0.6 * line(r + rough - 0.5, 0.04);
	}
	if (pattern == 1) {
		// Tread marks running through.
		float tread = line(abs(p.x) - 0.34, 0.12) * step(0.35, fract(p.y * 5.0 + abs(p.x) * 2.0));
		return tread * step(abs(p.y), 0.64);
	}
	if (pattern == 2) {
		float crack = line((fract(a * 7.0 / TAU + rough * 2.0) - 0.5) * r, 0.03) * smoothstep(0.18, 0.3, r) * step(r, 0.75);
		return crack + 0.55 * strata * step(0.35, r) + (1.0 - smoothstep(0.08, 0.2, r));
	}
	if (pattern == 3) {
		float facet = line(r * cos(mod(a, TAU / 5.0) - PI / 5.0) - 0.46, 0.05);
		return facet + 0.7 * line(r * cos(mod(a + 0.63, TAU / 5.0) - PI / 5.0) - 0.28, 0.045);
	}
	float arm = fract(a / TAU * 2.0 - r * 1.9 + t * 0.35);
	return smoothstep(0.55, 0.75, arm) * (1.0 - smoothstep(0.85, 1.0, arm)) * smoothstep(0.1, 0.2, r) * step(r, 0.76)
			+ (1.0 - smoothstep(0.1, 0.17, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
