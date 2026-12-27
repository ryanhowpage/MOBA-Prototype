shader_type spatial;
// Faster Than Light's ground patterns, each drawn twice a half step apart:
// amber where it was, violet where it is going, white where they still agree.
// Numbers follow `grounds` in redshift.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Fronts of light: bunched up ahead (+Y), stretched out behind.
float fronts(vec2 p, float t) {
	float m = 0.0;
	for (int i = 0; i < 4; i++) {
		float k = fract(float(i) * 0.25 + t * 0.35);
		m = max(m, line(length(p - vec2(0.0, 0.34 * (1.0 - k))) - k * 0.62, 0.035) * (1.0 - k * 0.6));
	}
	return m;
}

float chevrons(vec2 p, float t) {
	float v = p.y - abs(p.x) * 0.8;
	return line(fract(v * 2.6 - t * 1.2) - 0.5, 0.16) * step(abs(p.x), 0.42) * step(length(p), 0.72);
}

float drawn(vec2 p, float t) {
	float r = length(p);
	if (pattern == 1) {
		return chevrons(p, t);
	}
	if (pattern == 2 || pattern == 6) {
		// Falling back in: the same rings, inward.
		return line(fract(r * 3.2 + t * 0.9) - 0.5, 0.13) * step(r, 0.74) * smoothstep(0.05, 0.3, r);
	}
	if (pattern == 3) {
		float a = atan(p.y, p.x);
		return line(r - 0.60, 0.035) + line(r - 0.24, 0.035) + line(sin(a * 2.0) * r, 0.03) * step(0.24, r) * step(r, 0.60);
	}
	if (pattern == 5) {
		return line(r - 0.50, 0.04) + line(p.x, 0.03) * step(abs(p.y), 0.36);
	}
	return fronts(p, t);
}

float motif(vec2 p, float r, float a, float t) {
	return max(drawn(p + vec2(0.055, 0.0), t), drawn(p - vec2(0.055, 0.0), t));
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	vec2 p = r * vec2(cos(a), sin(a));
	float was = clamp(drawn(p + vec2(0.055, 0.0), t), 0.0, 1.0);
	float next = clamp(drawn(p - vec2(0.055, 0.0), t), 0.0, 1.0);
	vec3 two = vec3(1.15, 0.72, 0.14) * was + vec3(0.66, 0.30, 1.15) * next;
	two = mix(two, vec3(1.2), was * next);
	return two * (0.35 + 0.65 * smoothstep(0.0, 0.6, body)) + col * 0.10;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
