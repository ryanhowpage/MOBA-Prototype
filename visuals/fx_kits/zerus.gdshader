shader_type spatial;
// Zerus's ground patterns: drifting dust and the cracks it sets into.
// Pattern numbers follow `grounds` in zerus.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Bands of dust carried around the middle.
float drift(vec2 p, float r, float turn, float size) {
	float k = turn + r * 1.8;
	vec2 q = vec2(cos(k) * p.x - sin(k) * p.y, sin(k) * p.x + cos(k) * p.y) * size;
	return noise(q) * 0.65 + noise(q * 2.3 + 4.0) * 0.35;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return smoothstep(0.55, 0.8, drift(p, r, t * 0.5, 4.0)) * (1.0 - r);
	}
	if (pattern == 1) {
		return smoothstep(0.42, 0.85, drift(p, r, t * 0.45, 3.6)) * 0.75 * (1.0 - 0.4 * smoothstep(0.6, 0.85, r));
	}
	if (pattern == 2) {
		// Only the band hits, so only the band is filled (radius 1 is its outer edge).
		float band = smoothstep(0.70, 0.75, r);
		return band * (0.45 + 0.55 * smoothstep(0.4, 0.7, noise(vec2(a * 7.0 + t * 1.4, r * 14.0))));
	}
	if (pattern == 3) {
		return smoothstep(0.5, 0.75, drift(p, r * 2.4, -t * 2.5, 3.0)) * smoothstep(0.1, 0.3, r);
	}
	if (pattern == 4) {
		return line(r - 0.3, 0.05) + line(r - 0.5, 0.03);
	}
	if (pattern == 5) {
		return smoothstep(0.5, 0.75, noise(vec2(p.x * 2.0 - t * 3.0, p.y * 9.0))) * step(abs(p.y), 0.5);
	}
	if (pattern == 6) {
		// Cracks between plates.
		vec2 q = p * 3.2;
		vec2 c = floor(q);
		float near = 9.0;
		float next = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = c + vec2(float(x), float(y));
				float d = length(q - g - vec2(hash(g), hash(g + 7.7)));
				next = min(next, max(near, d));
				near = min(near, d);
			}
		}
		return 1.0 - smoothstep(0.02, 0.1, next - near);
	}
	return line(r - 0.45, 0.04) + step(0.0, p.x) * smoothstep(0.5, 0.8, drift(p, r, t, 4.0)) * step(r, 0.45);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
