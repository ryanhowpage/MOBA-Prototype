shader_type spatial;
// Corona's ground patterns: the face of a star, and the field that shapes it.
// Pattern numbers follow `grounds` in corona.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The face of a star: soft bright cells of every size with darker lanes
// between them, always turning over.
float grains(vec2 p, float t) {
	vec2 drift = vec2(vnoise(p * 0.7 + t * 0.25), vnoise(p * 0.7 - t * 0.22 + 7.0)) * 1.6;
	float n = 0.5 * vnoise(p * 1.1 + drift) + 0.32 * vnoise(p * 2.6 - drift + t * 0.4) + 0.18 * vnoise(p * 5.5 + t * 0.7);
	return smoothstep(0.30, 0.68, n);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// Sunspot: the boiling face of a star around one dark hole.
		return 0.75 + 0.25 * grains(p * 4.5, t);
	}
	if (pattern == 2) {
		// Coronal hole: arches of light with a gap in the middle.
		float ray = pow(max(abs(cos(a * 5.0)), 0.00001), 3.0);
		return line(r - 0.34 - 0.1 * ray, 0.05) + 0.6 * line(r - 0.52 - 0.18 * ray, 0.03) + 0.4 * line(r - 0.24, 0.03);
	}
	if (pattern == 3) {
		// Field lines: nested loops leaving one pole and coming back at the other.
		float s = abs(sin(a));
		return line(r - 0.78 * s, 0.035) + 0.8 * line(r - 0.52 * s, 0.03) + 0.6 * line(r - 0.28 * s, 0.03);
	}
	if (pattern == 4) {
		// Supernova: rings running outward through broken filaments.
		float torn = vnoise(vec2(a * 5.0, r * 6.0 - t));
		return line(fract(r * 3.0 - t * 0.9) - 0.5, 0.14) * smoothstep(0.25, 0.7, torn) + smoothstep(0.55, 0.9, vnoise(p * 7.0 + t * 0.2)) * 0.5;
	}
	return line(r - 0.5 - 0.08 * sin(a * 7.0 + t * 2.0), 0.07);
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 1) {
		return col;
	}
	vec2 p = r * vec2(cos(a), sin(a));
	float g = grains(p * 4.5, t);
	vec3 face = mix(vec3(0.62, 0.27, 0.01), mix(vec3(1.05, 0.66, 0.04), vec3(1.35, 1.15, 0.42), g * g), g);
	face *= 1.0 - 0.45 * smoothstep(0.45, 0.9, r);
	// The spot, off to one side, with filaments drawn into it.
	vec2 q = p - vec2(0.10, -0.06);
	float d = length(q) + 0.05 * vnoise(q * 9.0 + t * 0.2);
	float comb = 0.5 + 0.5 * sin(atan(q.y, q.x + 0.00001) * 26.0 + 3.0 * vnoise(q * 6.0));
	face = mix(mix(vec3(0.30, 0.11, 0.0), vec3(0.85, 0.45, 0.03), comb), face, smoothstep(0.27, 0.40, d));
	face = mix(vec3(0.05, 0.015, 0.0), face, smoothstep(0.13, 0.22, d));
	return face * body * 0.9;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
