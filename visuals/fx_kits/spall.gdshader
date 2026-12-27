shader_type spatial;
// Spall's ground patterns: a vein running through split rock.
// Pattern numbers follow `grounds` in spall.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float n = pattern == 3 ? 7.0 : 5.0;
	float bend = 0.10 * sin(r * 14.0 + floor(a / 6.2831853 * n + 0.5) * 2.0) + 0.05 * sin(r * 33.0);
	float s = abs(fract(a / 6.2831853 * n + 0.5 + bend * r) - 0.5) * 6.2831853 / n * r;
	float vein = (1.0 - smoothstep(0.0, 0.055 * (1.1 - r), s)) * step(r, 0.84);
	float hot = 0.65 + 0.35 * sin(r * 18.0 - t * 5.0);
	if (pattern == 0) {
		return line(r - 0.4, 0.04) + vein * 0.6;
	}
	if (pattern == 1) {
		return line(abs(p.x) - 0.25 + 0.03 * sin(p.y * 20.0), 0.05) * step(abs(p.y), 0.7);
	}
	if (pattern == 2) {
		return vein * hot + line(r - 0.16, 0.05);
	}
	// Claim stakes around the find.
	float stake = abs(fract(a / 6.2831853 * 14.0) - 0.5) * 2.0;
	return vein * hot * 1.2 + line(r - 0.22, 0.05) + 0.6 * step(stake, 0.35) * step(0.68, r) * step(r, 0.78);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
