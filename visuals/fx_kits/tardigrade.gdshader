shader_type spatial;
// Tardigrade's ground patterns: claw rakes, wet rings, his belly print, a
// roll track and dried-out hide. Pattern numbers follow `grounds` in
// tardigrade.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// How close `p` is to a body lying along Y: 1 on its outline.
float hide(vec2 p, float w) {
	return line(length(vec2(p.x / 0.34, p.y / 0.56)) - 1.0, w);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Three curved rakes.
		vec2 q = vec2(p.x + 0.22 * p.y * p.y, p.y);
		float m = 0.0;
		for (int i = 0; i < 3; i++) {
			float off = float(i - 1) * 0.3;
			m += line(q.x - off - 0.1, 0.1 * (0.75 - abs(p.y)));
		}
		return m * step(abs(p.y), 0.72);
	}
	if (pattern == 1) {
		// Rings running out over a puddle.
		float wob = 0.03 * sin(a * 4.0 + t);
		return line(fract((r + wob) * 3.0 - t * 0.6) - 0.5, 0.2) * step(r, 0.78) * (1.0 - 0.6 * r);
	}
	if (pattern == 2) {
		// His own shape pressed into the floor: a long body, eight feet, and
		// cracks running off it.
		float body = hide(p, 0.12);
		float folds = line(fract(p.y * 4.0) - 0.5, 0.14) * step(length(vec2(p.x / 0.3, p.y / 0.5)), 1.0) * 0.6;
		float feet = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 f = vec2(abs(p.x) - 0.47, p.y - (float(i) - 1.5) * 0.28);
			feet += 1.0 - smoothstep(0.06, 0.09, length(f));
		}
		float bent = a + 0.12 * sin(r * 19.0);
		float cracks = line((fract(bent * 9.0 / TAU) - 0.5) * r, 0.02) * smoothstep(0.5, 0.6, r) * step(r, 0.86);
		return body + folds + feet + cracks;
	}
	if (pattern == 3) {
		// A round body's track: the smooth middle and claw pricks either side.
		float rut = line(abs(p.x) - 0.2, 0.05);
		float prick = (1.0 - smoothstep(0.1, 0.16, length(vec2((abs(p.x) - 0.42) * 3.0, fract(p.y * 5.0 + step(0.0, p.x) * 0.5) - 0.5))));
		return (rut + prick) * step(abs(p.y), 0.74);
	}
	// Dry hide: a cracked skin of little plates.
	vec2 g = p * 4.5;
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
	return (1.0 - smoothstep(0.05, 0.14, d2 - d1)) * step(r, 0.8);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
