shader_type spatial;
// Mother Lode's ground patterns: cut crystals and the bands of a split geode.
// Pattern numbers follow `grounds` in visuals/fx_kits/spall.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A six-sided cut stone seen from above, `size` across.
float gem(vec2 p, float size) {
	vec2 q = abs(p) / size;
	float d = max(q.x * 0.866 + q.y * 0.5, q.y);
	float k = mod(atan(p.y, p.x) + 6.2831853 / 12.0, 6.2831853 / 6.0) - 6.2831853 / 12.0;
	float facet = line(sin(k - 0.5236) * length(p) / size, 0.10) + line(sin(k + 0.5236) * length(p) / size, 0.10);
	return line(d - 1.0, 0.16) + line(d - 0.5, 0.12) + 0.7 * facet * step(0.5, d) * step(d, 1.0);
}

// The wavy bands of a geode's cut face.
float bands(vec2 p, float r, float a) {
	float wave = r + 0.035 * sin(a * 5.0) + 0.02 * sin(a * 11.0 + 1.0);
	return line(wave - 0.50, 0.03) + line(wave - 0.58, 0.03) + line(wave - 0.67, 0.045);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return gem(p, 0.42) + line(r - 0.64, 0.035);
	}
	if (pattern == 1) {
		// Crystals thrown back.
		float k = abs(fract(a * 7.0 / TAU) - 0.5);
		return line(k * r * 1.3 - (0.62 - r) * 0.32, 0.05) * step(0.22, r) * step(r, 0.62) + line(r - 0.70, 0.04);
	}
	if (pattern == 2) {
		return bands(p, r, a) + line(sin(a * 3.0 + 0.9 * sin(r * 9.0 - t)) * r, 0.05) * step(r, 0.44);
	}
	// A geode: its bands and the points of crystal inside.
	float k = abs(fract(a * 9.0 / TAU + 0.02 * sin(t)) - 0.5);
	float tooth = line(k * r * 1.5 - (r - 0.20) * 0.42, 0.045) * step(0.20, r) * step(r, 0.46);
	return bands(p, r, a) + tooth;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
