shader_type spatial;
// Matriarch's ground patterns: round elephant prints under a night sky.
// Pattern numbers follow `grounds` in matriarch.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// One round print `s` wide with three toes toward +y.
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

// Small stars that twinkle, about `n` across.
float stars(vec2 p, float n, float t) {
	vec2 g = p * n;
	vec2 c = floor(g);
	float h = hash(c);
	vec2 f = fract(g) - 0.5 - (vec2(hash(c + 7.1), hash(c + 3.7)) - 0.5) * 0.6;
	return step(0.62, h) * (1.0 - smoothstep(0.0, 0.16, length(f))) * (0.55 + 0.45 * sin(t * 4.0 + h * 40.0));
}

float motif(vec2 p, float r, float a, float t) {
	float sky = 0.8 * stars(p, 9.0, t);
	if (pattern == 0) {
		// Run Them Down: prints passing underneath.
		float y = fract(t * 0.5);
		return max(print_at(p, vec2(-0.3, mix(0.6, -0.9, y)), 0.22), print_at(p, vec2(0.3, mix(0.6, -0.9, fract(y + 0.5))), 0.22)) * (1.0 - smoothstep(0.6, 0.95, r));
	}
	if (pattern == 1) {
		// Hind Kick: two prints side by side.
		return max(max(print_at(p, vec2(-0.34, 0.0), 0.3), print_at(p, vec2(0.34, 0.0), 0.3)), sky);
	}
	if (pattern == 2) {
		// Trumpet: rings of sound opening from one great print.
		float rings = pow(0.5 + 0.5 * sin(r * 24.0 - t * 14.0), 6.0) * smoothstep(0.3, 0.5, r);
		return max(max(print_at(p, vec2(0.0, -0.04), 0.3), rings * 0.75), sky * 0.7);
	}
	if (pattern == 3) {
		// Ride Along: the saddle blanket's diamonds in a ring.
		float s = abs(mod(a + 0.2 * t, PI / 5.0) - PI / 10.0) * 6.0;
		return max(1.0 - smoothstep(0.1, 0.15, abs(r - 0.66) + s * 0.12), line(r - 0.44, 0.03));
	}
	// Stampede: the herd's prints, all the same way.
	vec2 g = p * 3.2 + vec2(0.0, 0.0);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	return max(print_at(fract(g) - 0.5, vec2(0.0), 0.34) * (1.0 - smoothstep(0.7, 0.9, r)), sky);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
