shader_type spatial;
// Coral Reef's ground patterns: round prints on a sea floor, nets of light and
// coral. Pattern numbers follow `grounds` in matriarch.gd.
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

// The net of light on a sea floor.
float net(vec2 p, float t) {
	vec2 g = p * 4.0 + 0.3 * vec2(sin(p.y * 6.0 + t), cos(p.x * 6.0 - t * 0.8));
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
	return 1.0 - smoothstep(0.02, 0.2, d2 - d1);
}

// Coral branches running in from the rim, `n` of them.
float branches(float r, float a, float n) {
	float u = (fract(a * n / 6.2831853) - 0.5) * 6.2831853 / n * r;
	float m = line(u - 0.03 * sin(r * 20.0), 0.03) * smoothstep(0.42, 0.5, r);
	m = max(m, line(abs(u) - (r - 0.6) * 0.6, 0.026) * step(0.6, r));
	return m * step(r, 0.86);
}

float motif(vec2 p, float r, float a, float t) {
	float sea = 0.4 * net(p, t);
	if (pattern == 0) {
		float y = fract(t * 0.5);
		return max(print_at(p, vec2(-0.3, mix(0.6, -0.9, y)), 0.22), print_at(p, vec2(0.3, mix(0.6, -0.9, fract(y + 0.5))), 0.22)) * (1.0 - smoothstep(0.6, 0.95, r));
	}
	if (pattern == 1) {
		return max(max(print_at(p, vec2(-0.34, 0.0), 0.3), print_at(p, vec2(0.34, 0.0), 0.3)), sea);
	}
	if (pattern == 2) {
		float rings = pow(max(0.5 + 0.5 * sin(r * 24.0 - t * 14.0), 0.0001), 6.0) * smoothstep(0.3, 0.5, r);
		return max(max(print_at(p, vec2(0.0, -0.04), 0.3), rings * 0.6), max(branches(r, a, 11.0) * 0.8, sea * 0.6));
	}
	if (pattern == 3) {
		return max(branches(r, a + 0.1 * t, 9.0), line(r - 0.44, 0.03));
	}
	vec2 g = p * 3.2;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	return max(print_at(fract(g) - 0.5, vec2(0.0), 0.34) * (1.0 - smoothstep(0.7, 0.9, r)), sea);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
