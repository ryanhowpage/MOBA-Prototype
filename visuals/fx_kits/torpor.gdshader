shader_type spatial;
// Torpor's ground patterns: her markings, as if dusted onto the deck.
// Pattern numbers follow `grounds` in torpor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// One shut eye `s` wide at the origin: the lid and five lashes.
float shut_eye(vec2 p, float s) {
	p /= s;
	float lid = line(length(p + vec2(0.0, 0.75)) - 1.05, 0.10) * step(0.0, p.y + 0.05) * step(abs(p.x), 0.85);
	float a = atan(p.x, p.y + 0.75);
	float l = length(p + vec2(0.0, 0.75));
	float lash = line((abs(fract(a * 2.6 + 0.5) - 0.5)) / 2.6 * l, 0.05) * step(1.05, l) * step(l, 1.38) * step(abs(p.x), 0.95);
	return max(lid, lash);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		// Dust: soft grains lying in slow rings.
		float ring = floor(r * 6.0);
		float n = 7.0 + ring * 6.0;
		vec2 q = vec2(fract((a / 6.2831853 + 0.03 * t * (mod(ring, 2.0) - 0.5) + hash(vec2(ring, 3.0))) * n) - 0.5, fract(r * 6.0) - 0.5);
		return 0.8 * line(length(q * vec2(r * 6.2831853 / n * 6.0, 1.0)), 0.22) * smoothstep(0.1, 0.25, r);
	}
	if (pattern == 1) {
		// Two wings laid open, an eye on each.
		vec2 q = vec2(abs(p.x), p.y);
		float edge = line(length((q - vec2(0.42, 0.05)) * vec2(1.0, 1.35 + 0.5 * q.x)) - 0.42, 0.06);
		float eye = line(length(q - vec2(0.45, 0.02)) - 0.14, 0.05) + line(length(q - vec2(0.45, 0.02)), 0.06);
		return edge + eye + line(q.x, 0.03) * step(abs(p.y), 0.5);
	}
	if (pattern == 2) {
		// Thread wound over and over.
		float w = a / 6.2831853 + r * 5.0;
		return 0.7 * line(abs(fract(w) - 0.5), 0.14) * smoothstep(0.1, 0.2, r) * step(r, 0.82);
	}
	if (pattern == 3) {
		// Dust blown out in feathered lines.
		float k = a * 7.0 / 6.2831853;
		float f = abs(fract(k + 0.25 * r) - 0.5);
		return line(f * r, 0.03 + 0.03 * r) * (0.4 + 0.6 * step(0.35, fract(r * 9.0 - t))) * smoothstep(0.15, 0.3, r);
	}
	// A great six-armed flake with the shut eye asleep in the middle.
	float s = abs(mod(a + 0.5235988, 1.0471976) - 0.5235988);
	vec2 q = vec2(cos(s), sin(s)) * r;
	float arms = line(q.y, 0.028) * step(0.40, r) * step(r, 0.80);
	for (int i = 0; i < 3; i++) {
		vec2 b = q - vec2(0.48 + 0.11 * float(i), 0.0);
		arms = max(arms, line(b.y - b.x * 1.3, 0.035) * step(0.0, b.x) * step(b.x, 0.11 - 0.02 * float(i)));
	}
	float hex = line(q.x - 0.36, 0.035);
	return arms * 0.8 + hex * 0.8 + shut_eye(vec2(p.x, p.y), 0.25);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
