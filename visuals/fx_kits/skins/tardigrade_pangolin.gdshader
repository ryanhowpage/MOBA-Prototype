shader_type spatial;
// Pangolin's ground patterns: claw furrows, ripples in sand, rows of scales.
// Pattern numbers follow `grounds` in tardigrade.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Rows of overlapping scales, `n` across: bright on each scale's lower edge.
float scales(vec2 p, float n) {
	vec2 g = p * n;
	float row = floor(g.y);
	g.x += 0.5 * mod(row, 2.0);
	vec2 f = vec2(fract(g.x) - 0.5, fract(g.y));
	float d = length(vec2(f.x, (f.y - 1.0) * 0.9));
	return line(d - 0.52, 0.09) + 0.25 * smoothstep(0.5, 0.0, d);
}

// Wind ripples.
float dunes(vec2 p, float t) {
	return line(fract(p.y * 4.5 + 0.35 * sin(p.x * 5.0 + p.y * 2.0) + t * 0.15) - 0.5, 0.16);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		vec2 q = vec2(p.x + 0.16 * p.y * p.y, p.y);
		float m = 0.0;
		for (int i = 0; i < 3; i++) {
			m += line(q.x - float(i - 1) * 0.32 - 0.06, 0.12 * (0.78 - abs(p.y)));
		}
		return m * step(abs(p.y), 0.76) + 0.25 * dunes(p, t);
	}
	if (pattern == 1) {
		return line(fract((r + 0.04 * sin(a * 6.0)) * 3.0 - t * 0.5) - 0.5, 0.2) * step(r, 0.78) * (1.0 - 0.6 * r);
	}
	if (pattern == 2) {
		// A round of scales opening from the middle, in three rows.
		float k = r * 4.2;
		float row = floor(k);
		float s = fract(a / 6.2831853 * (6.0 + row * 5.0) + 0.5 * mod(row, 2.0)) - 0.5;
		float d = length(vec2(s * 1.05, fract(k) * 0.8));
		return (line(d - 0.5, 0.09) + 0.3 * smoothstep(0.5, 0.1, d)) * step(r, 0.86) * step(0.2, r);
	}
	if (pattern == 3) {
		float rut = line(abs(p.x) - 0.24, 0.05);
		return (rut + 0.8 * scales(p, 5.0) * step(abs(p.x), 0.24) + 0.3 * dunes(p, t) * step(0.3, abs(p.x))) * step(abs(p.y), 0.76);
	}
	return scales(p, 5.0) * step(r, 0.8);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
