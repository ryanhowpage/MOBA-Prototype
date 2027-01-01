shader_type spatial;
// Never Forgets' ground patterns: round prints on a cracked temple floor.
// Pattern numbers follow `grounds` in matriarch.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float print_at(vec2 p, vec2 at, float s) {
	vec2 q = (p - at) / s;
	float pad = 1.0 - smoothstep(0.62, 0.78, length(q));
	float toes = 0.0;
	for (int i = -1; i <= 1; i++) {
		float a = float(i) * 0.62;
		toes = max(toes, 1.0 - smoothstep(0.13, 0.22, length(q - vec2(sin(a), cos(a)) * 0.98)));
	}
	return max(pad * (0.55 + 0.45 * line(length(q) - 0.45, 0.1)), toes);
}

// Broken paving, bright along the breaks.
float mended(vec2 p, float n, float w) {
	vec2 g = p * n;
	vec2 cell = floor(g);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(g - c - vec2(hash(c), hash(c + 7.3)));
			d2 = d < d1 ? d1 : min(d2, d);
			d1 = min(d1, d);
		}
	}
	return 1.0 - smoothstep(0.0, w, d2 - d1);
}

float motif(vec2 p, float r, float a, float t) {
	float floor_ = 0.6 * mended(p, 3.4, 0.09);
	if (pattern == 0) {
		float y = fract(t * 0.5);
		return max(print_at(p, vec2(-0.3, mix(0.6, -0.9, y)), 0.22), print_at(p, vec2(0.3, mix(0.6, -0.9, fract(y + 0.5))), 0.22)) * (1.0 - smoothstep(0.6, 0.95, r));
	}
	if (pattern == 1) {
		return max(max(print_at(p, vec2(-0.34, 0.0), 0.3), print_at(p, vec2(0.34, 0.0), 0.3)), floor_);
	}
	if (pattern == 2) {
		float rings = pow(max(0.5 + 0.5 * sin(r * 24.0 - t * 14.0), 0.0001), 6.0) * smoothstep(0.3, 0.5, r);
		return max(max(print_at(p, vec2(0.0, -0.04), 0.3), rings * 0.6), floor_);
	}
	if (pattern == 3) {
		// A border of small elephants' prints between two lines.
		float s = fract(a / 6.2831853 * 14.0 + 0.1 * t) - 0.5;
		return max(1.0 - smoothstep(0.09, 0.13, length(vec2(s * 0.3, r - 0.62))), line(r - 0.44, 0.03) + line(r - 0.8, 0.03));
	}
	vec2 g = p * 3.2;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	return max(print_at(fract(g) - 0.5, vec2(0.0), 0.34) * (1.0 - smoothstep(0.7, 0.9, r)), floor_);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
