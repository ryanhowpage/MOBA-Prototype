shader_type spatial;
// Lava Panther's ground patterns: claw marks, cracked glass and a cat's eyes.
// Pattern numbers follow `grounds` in visuals/fx_kits/cinder.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Cracked glass: jagged spokes with cross cracks between them.
float glass(float r, float a, float spokes) {
	float wob = 0.10 * sin(r * 21.0) + 0.05 * sin(r * 47.0);
	float s = abs(fract(a * spokes / TAU + wob) - 0.5);
	float spoke = smoothstep(0.045 / max(r, 0.12), 0.0, s) * step(0.12, r);
	float web = line(r - 0.42 - 0.10 * abs(fract(a * spokes / TAU) - 0.5), 0.025) + line(r - 0.68 - 0.12 * abs(fract(a * spokes / TAU + 0.5) - 0.5), 0.02);
	return spoke + 0.8 * web;
}

float claw(vec2 p, float x, float tall) {
	float v = p.y / tall;
	return smoothstep(0.012, -0.012, abs(p.x - x - 0.08 * v * v) - 0.036 * sqrt(max(1.0 - v * v, 0.0))) * step(abs(v), 1.0);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return glass(r, a, 7.0) * step(r, 0.76);
	}
	if (pattern == 1) {
		return claw(p, -0.36, 0.42) + claw(p, -0.12, 0.56) + claw(p, 0.12, 0.56) + claw(p, 0.36, 0.42);
	}
	if (pattern == 2) {
		return glass(r, a, 11.0) * step(r, 0.8) + (1.0 - smoothstep(0.08, 0.16, r));
	}
	if (pattern == 3) {
		// Two eyes, slit down the middle.
		vec2 q = vec2(abs(p.x) - 0.27, p.y + 0.12 * (abs(p.x) - 0.27));
		float lid = abs(q.y) - 0.15 * (1.0 - pow(max(abs(q.x) / 0.21, 0.0001), 1.8));
		return smoothstep(0.02, -0.02, lid) * step(abs(q.x), 0.21) * smoothstep(0.02, 0.045, abs(q.x));
	}
	return glass(r, a, 14.0) * step(r, 0.82) + (1.0 - smoothstep(0.10, 0.2, r));
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
