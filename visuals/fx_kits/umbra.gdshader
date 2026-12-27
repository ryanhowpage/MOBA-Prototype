shader_type spatial;
// Umbra's ground patterns: shadows of a covered sun. Pattern numbers follow
// `grounds` in umbra.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How bright the gold is; everywhere else inside is shadow.
float gold(vec2 p, float r, float a, float t) {
	float wisp = vnoise(vec2(a * 6.0, r * 5.0 - t * 0.7));
	if (pattern == 1) {
		// Crescents under a tree in an eclipse.
		float g = 0.0;
		for (int i = 0; i < 5; i++) {
			float b = float(i) * 1.2566 + 0.3;
			vec2 q = p - 0.5 * vec2(cos(b), sin(b));
			g = max(g, (1.0 - smoothstep(0.15, 0.17, length(q))) * smoothstep(0.13, 0.16, length(q - vec2(0.07, 0.03))));
		}
		return g;
	}
	if (pattern == 2) {
		return line(r - 0.40, 0.05) + smoothstep(0.4, 0.9, wisp) * smoothstep(0.40, 0.44, r) * (1.0 - smoothstep(0.45, 0.85, r));
	}
	if (pattern == 3) {
		// Three nested shadows, each off center: penumbra, umbra, antumbra.
		return line(length(p) - 0.72, 0.03) + 0.8 * line(length(p - vec2(0.12, 0.0)) - 0.5, 0.03) + 0.8 * line(length(p - vec2(0.2, 0.0)) - 0.28, 0.03);
	}
	if (pattern == 4) {
		// Full Eclipse: the shadow bands that race over the ground at totality.
		float band = sin((p.x + 0.35 * p.y) * 26.0 + 3.0 * vnoise(p * 3.0) + t * 2.4);
		return line(r - 0.30, 0.018) * 0.9 + smoothstep(0.90, 1.0, band) * 0.09 * smoothstep(0.32, 0.5, r)
				+ smoothstep(0.5, 0.95, wisp) * smoothstep(0.30, 0.32, r) * (1.0 - smoothstep(0.32, 0.6, r)) * 0.8;
	}
	return line(r - 0.6, 0.05) * smoothstep(-0.4, 0.9, cos(a - 0.7));
}

float motif(vec2 p, float r, float a, float t) {
	return pattern == 0 ? gold(p, r, a, t) : 0.72 + 0.28 * clamp(gold(p, r, a, t), 0.0, 1.0);
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	float g = clamp(gold(r * vec2(cos(a), sin(a)), r, a, t), 0.0, 1.0);
	return mix(vec3(0.018, 0.010, 0.030), vec3(1.25, 0.92, 0.20), g);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
