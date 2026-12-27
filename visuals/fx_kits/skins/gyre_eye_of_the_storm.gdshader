shader_type spatial;
// Eye Of The Storm's ground patterns: rain rings, wind drawn as curls, and an
// eye that looks up. Numbers follow `grounds` in gyre_eye_of_the_storm.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Her form: 1 shepherd, 2 storm, 3 eye.
uniform int form = 1;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Rings where drops fall, one in each cell of a grid.
float drops(vec2 p, float t, float size) {
	float out_ = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 g = p * size + float(k) * 4.7;
		vec2 c = floor(g);
		float h = hash(c + float(k) * 9.0);
		float u = fract(t * 0.9 + h * 7.0);
		vec2 d = fract(g) - 0.5 - 0.22 * (vec2(hash(c + 2.0), hash(c + 5.0)) - 0.5);
		out_ += line(length(d) - 0.36 * u, 0.045) * (1.0 - u) * step(0.25, h);
	}
	return out_;
}

// Thin arms of wind that wind in toward the middle.
float arms(float r, float a, float t, float count, float wind) {
	float s = sin(a * count + wind * log(max(r, 0.05)) * count - t);
	return smoothstep(0.80, 0.97, s);
}

// An iris: fine threads round a dark pupil.
float iris(vec2 p, float r, float a, float t) {
	float threads = noise(vec2(cos(a), sin(a)) * 9.0 + r * 1.5) * 0.6 + noise(vec2(cos(a), sin(a)) * 21.0 - r * 2.0) * 0.4;
	return smoothstep(0.17, 0.22, r) * smoothstep(0.62, 0.40, r) * (0.35 + 0.9 * threads) + line(r - 0.18, 0.03) + 0.8 * line(r - 0.60, 0.03);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return arms(r, a, t * 2.0, 3.0, 1.6) * smoothstep(0.1, 0.3, r) + drops(p, t, 5.0);
	}
	if (pattern == 1) {
		return arms(r, a, t * 3.0, 4.0, 2.2) * smoothstep(0.15, 0.4, r);
	}
	if (pattern == 2) {
		// Storm Wall: rain at the edge, dry in the middle.
		return drops(p, t, 7.0) * smoothstep(0.42, 0.66, r) + 0.8 * arms(r, a, t * 1.5, 3.0, 1.3) * smoothstep(0.45, 0.75, r);
	}
	if (pattern == 3) {
		return form == 3 ? iris(p, r, a, t) : arms(r, a, t * 2.0, 5.0, 1.0) * smoothstep(0.5, 0.7, r) + line(r - 0.34, 0.04);
	}
	// Great Red Spot: the eye of a storm seen from above.
	float eye = form == 3 ? 0.8 * iris(p / 0.72, r / 0.72, a, t) : line(r - 0.26, 0.03);
	return eye + drops(p, t, 9.0) * smoothstep(0.35, 0.6, r) + 0.7 * arms(r, a, t, 4.0, 1.7) * smoothstep(0.42, 0.7, r);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
