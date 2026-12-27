shader_type spatial;
// Unbroken Line's ground patterns: shields laid edge to edge, seen from above.
// Pattern numbers follow `grounds` in cordon.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// How far `p` is outside a shield 1 tall round its middle, its point at -Y.
float heater(vec2 p) {
	p.x = abs(p.x);
	float side = p.x - 0.36;
	float top = p.y - 0.46 + 0.10 * p.x;
	float low = dot(p - vec2(0.36, 0.0), normalize(vec2(1.0, -0.72)));
	return max(max(side, top), low);
}

// `n` shields in a ring at radius `mid`, `tall` long, points inward.
float rank(float r, float a, float n, float mid, float tall) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	float d = heater(vec2(sin(b) * r, cos(b) * r - mid) / tall);
	return line(d, 0.07) + 0.25 * step(d, 0.0) + 0.6 * line(d + 0.17, 0.035) * step(d, 0.0);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return rank(r, a + t * 0.8, 6.0, 0.55, 0.52);
	}
	if (pattern == 2) {
		return max(rank(r, a, 8.0, 0.60, 0.42), line(r - 0.30, 0.04));
	}
	if (pattern == 3) {
		// Two rows close inward, one half a shield behind the other.
		float lit = 0.7 + 0.3 * sin(r * 14.0 + t * 6.0);
		return max(rank(r, a, 14.0, 0.70, 0.30), rank(r, a + 0.3307, 9.0, 0.42, 0.28)) * lit;
	}
	if (pattern == 4) {
		return max(rank(r, a, 12.0, 0.66, 0.34), rank(r, a, 6.0, 0.32, 0.32));
	}
	return rank(r, a, 7.0, 0.55, 0.46);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
