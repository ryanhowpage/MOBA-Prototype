shader_type spatial;
// Forge God's ground patterns: an anvil, plates and hammer rings with gold in
// the cracks. Pattern numbers follow `grounds` in visuals/fx_kits/crucible.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float box(vec2 p, vec2 b, float w) {
	vec2 d = abs(p) - b;
	return line(max(d.x, d.y), w);
}

// An anvil from the side, its foot toward the camera.
float anvil(vec2 p) {
	float w = p.y < -0.10 ? 0.44 : mix(0.15, 0.34, smoothstep(0.08, 0.28, p.y));
	return max(line(abs(p.x) - w, 0.045) * step(abs(p.y), 0.28), line(abs(p.y) - 0.28, 0.045) * step(abs(p.x), p.y < 0.0 ? 0.46 : 0.36));
}

// Gold in the seams between broken plates.
float seams(vec2 p, float k) {
	vec2 g = p * k;
	vec2 c0 = floor(g);
	float near = 9.0;
	float next = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = c0 + vec2(float(i), float(j));
			vec2 d = c + 0.15 + 0.7 * vec2(hash(c), hash(c + vec2(9.1, 23.7))) - g;
			float m = length(d);
			next = m < near ? near : min(next, m);
			near = min(near, m);
		}
	}
	return 1.0 - smoothstep(0.02, 0.10, next - near);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Six plates shoulder to shoulder.
		float k = abs(fract(a * 6.0 / TAU) - 0.5) * TAU / 6.0;
		return box(vec2(k * r, r - 0.55), vec2(0.20, 0.13), 0.05) + line(r - 0.28, 0.04);
	}
	if (pattern == 1) {
		return seams(p + 5.0, 2.8) * (1.0 - smoothstep(0.70, 0.78, r)) + 0.6 * line(fract(r * 2.4 - t * 0.6) - 0.5, 0.10) * step(r, 0.76);
	}
	if (pattern == 2) {
		return box(p, vec2(0.36, 0.44), 0.05) + box(p, vec2(0.24, 0.32), 0.03) + line(abs(p.x) + abs(p.y) - 0.14, 0.05);
	}
	if (pattern == 3) {
		return line(r - 0.30, 0.06) + line(r - 0.50, 0.045) + line(r - 0.68, 0.03);
	}
	return anvil(p * 1.7) + 0.7 * seams(p + 5.0, 3.2) * step(0.44, r) * (1.0 - smoothstep(0.70, 0.78, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
