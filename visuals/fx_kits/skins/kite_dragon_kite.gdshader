shader_type spatial;
// Dragon Kite's ground patterns: rows of dragon scales, round a kite.
// Pattern numbers follow `grounds` in ../kite.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A row of scales with their round ends outward, `n` of them at `far`.
float scales(float r, float a, float far, float n, float deep) {
	float u = fract(a / 6.2831853 * n) - 0.5;
	return line(r - far - deep * (sqrt(max(0.26 - u * u, 0.0)) * 2.0 - 0.5), 0.022);
}

// A diamond kite, `size` from its middle to its tip.
float diamond(vec2 p, float size) {
	p.y = -p.y;
	float d = abs(p.x) * 1.35 + (p.y > 0.0 ? p.y * 1.25 : -p.y * 0.8);
	return line(d - size, 0.03) + step(d, size) * 0.6 * (line(p.x, 0.018) + line(p.y, 0.018));
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Drone Volley: small kites in a line.
		return diamond(p - vec2(0.0, 0.42), 0.2) + diamond(p, 0.2) + diamond(p + vec2(0.0, 0.42), 0.2);
	}
	float b = a + 0.25 * t;
	float rows = scales(r, b, 0.72, 20.0, 0.1) + 0.8 * scales(r, b + 0.157, 0.58, 20.0, 0.1);
	if (pattern == 3) {
		rows += 0.6 * scales(r, b, 0.45, 14.0, 0.09);
		float turn = 0.5 * t;
		return rows + diamond(mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p, 0.26);
	}
	return rows * (pattern == 4 ? 0.7 : 1.0) + (pattern == 2 ? scales(r, -b, 0.34, 12.0, 0.1) : 0.0);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
