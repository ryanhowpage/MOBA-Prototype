shader_type spatial;
// Kaiju's ground patterns: his claws through a city seen from above. Pattern
// numbers follow `grounds` in tardigrade.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Blocks of houses with streets between them, about `n` across.
float city(vec2 p, float n, float t) {
	vec2 g = p * n;
	vec2 c = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	float h = hash(c);
	float block = 1.0 - smoothstep(0.32, 0.36, max(f.x, f.y));
	float inner = 1.0 - smoothstep(0.16, 0.2, max(f.x, f.y));
	return block * 0.35 + inner * step(0.45, h) * (0.6 + 0.4 * sin(t * 2.0 + h * 30.0));
}

float jag(float r, float a, float n) {
	float bent = a + 0.16 * sin(r * 17.0) + 0.1 * sin(r * 39.0);
	return line((fract(bent * n / 6.2831853) - 0.5) * r, 0.028);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		vec2 q = vec2(p.x + 0.2 * p.y * p.y, p.y);
		float m = 0.0;
		for (int i = 0; i < 3; i++) {
			m += line(q.x - float(i - 1) * 0.3 - 0.1, 0.11 * (0.75 - abs(p.y)));
		}
		return m * step(abs(p.y), 0.72) + 0.3 * city(p, 6.0, t) * step(r, 0.85);
	}
	if (pattern == 1) {
		return line(fract((r + 0.03 * sin(a * 4.0 + t)) * 3.0 - t * 0.6) - 0.5, 0.2) * step(r, 0.78) * (1.0 - 0.6 * r);
	}
	if (pattern == 2) {
		// His shadow over the blocks, and cracks running off it.
		float body = 1.0 - smoothstep(0.9, 1.05, length(vec2(p.x / 0.36, p.y / 0.56)));
		return city(p, 5.5, t) * (1.0 - body) * step(r, 0.86) * 0.7 + jag(r, a, 8.0) * smoothstep(0.42, 0.55, r) * step(r, 0.86) + 0.35 * body;
	}
	if (pattern == 3) {
		float road = line(abs(p.x) - 0.26, 0.04) + line(p.x, 0.04) * step(0.4, fract(p.y * 4.0 + t));
		return (road + 0.6 * city(p, 6.0, t) * step(0.32, abs(p.x))) * step(abs(p.y), 0.78);
	}
	return jag(r, a, 7.0) * smoothstep(0.1, 0.2, r) * step(r, 0.84);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
