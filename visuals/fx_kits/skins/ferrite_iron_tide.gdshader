shader_type spatial;
// Iron Tide's ground patterns: filings combed into waves and field lines.
// Pattern numbers follow `grounds` in ferrite.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Combed filings: short strokes along the lines of `v`.
float comb(float v, float along, float n) {
	float grain = 0.55 + 0.45 * step(0.35, fract(along * 7.0 + hash(vec2(floor(v * n), 3.0)) * 5.0));
	return line(fract(v * n) - 0.5, 0.22) * grain;
}

float motif(vec2 p, float r, float a, float t) {
	float swell = r + 0.035 * sin(a * 7.0 + t * 1.2);
	float waves = comb(swell - t * 0.05, a, 7.0) * smoothstep(0.16, 0.26, r) * step(r, 0.80);
	if (pattern == 0) {
		return line(r - 0.22, 0.05) + 0.8 * comb(swell, a, 5.0) * step(0.32, r) * step(r, 0.76);
	}
	if (pattern == 1) {
		// Filings over a magnet: arcs from one pole to the other.
		vec2 q = abs(p);
		float field = length(vec2(q.x - 0.36, q.y));
		return comb(field, atan(q.y, q.x - 0.36), 8.0) * step(r, 0.78) + line(length(vec2(abs(p.x) - 0.36, p.y)) - 0.08, 0.04);
	}
	if (pattern == 2) {
		float teeth = abs(fract(a * 14.0 / 6.2831853) - 0.5) * 2.0;
		return line(r - 0.36, 0.05) + smoothstep(0.0, 0.08, (1.0 - teeth) * 0.30 - abs(r - 0.42)) * step(0.42, r);
	}
	if (pattern == 3) {
		return comb(p.y + 0.05 * sin(p.x * 9.0 + t * 3.0), p.x, 5.0) * step(abs(p.y), 0.5) * step(abs(p.x), 0.74);
	}
	// Slam: a trident in the swell.
	float shaft = line(p.x, 0.05) * step(-0.52, p.y) * step(p.y, 0.62);
	float fork = line(length(vec2(p.x, p.y + 0.22)) - 0.24, 0.05) * step(-0.24, p.y) + line(abs(p.x) - 0.24, 0.05) * step(-0.5, p.y) * step(p.y, -0.22);
	return max(shaft, fork) + waves * step(0.45, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
