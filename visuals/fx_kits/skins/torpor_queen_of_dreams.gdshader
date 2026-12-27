shader_type spatial;
// Queen Of Dreams' ground patterns: a bedroom's quilts, moons and stars.
// Pattern numbers follow `grounds` in torpor.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

vec2 fold(float r, float a, float n) {
	float w = 6.2831853 / n;
	float k = mod(a + w * 0.5, w) - w * 0.5;
	return vec2(cos(k), sin(k)) * r;
}

// Signed distance to a five-pointed star of radius r, one point along +x.
float star(vec2 p, float r) {
	vec2 q = fold(length(p), atan(p.y, p.x), 5.0);
	q.y = abs(q.y);
	vec2 tip = vec2(r, 0.0);
	vec2 dip = vec2(cos(0.6283185), sin(0.6283185)) * r * 0.46;
	vec2 e = dip - tip;
	vec2 n = normalize(vec2(-e.y, e.x));
	return dot(q - tip, n) * sign(dot(vec2(0.0) - tip, n)) * -1.0;
}

// Signed distance to a crescent.
float crescent(vec2 p, float r) {
	return max(length(p) - r, r * 0.80 - length(p - vec2(r * 0.42, 0.0)));
}

float drawn(float d) {
	return max(line(d, 0.022), smoothstep(0.01, -0.02, d) * 0.28);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 0) {
		return drawn(star(p, 0.42)) + drawn(star(fold(r, a + 0.63, 5.0) - vec2(0.72, 0.0), 0.12));
	}
	if (pattern == 1) {
		// Quilted wings: scallops in rows.
		float row = floor(r * 5.0);
		float k = fract(a * (4.0 + row * 2.0) / 6.2831853 + row * 0.5) - 0.5;
		return line(fract(r * 5.0) - 0.25 - 1.6 * k * k, 0.09) * step(0.2, r) * step(r, 0.82);
	}
	if (pattern == 2) {
		// A buttoned quilt.
		vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p * 3.6;
		vec2 g = abs(fract(q) - 0.5);
		float seam = max(line(0.5 - g.x, 0.035), line(0.5 - g.y, 0.035));
		return (seam * 0.7 + line(length(0.5 - g), 0.09)) * step(r, 0.84);
	}
	if (pattern == 3) {
		// Feathers lying in a ring.
		vec2 q = fold(r, a + 0.35 * r, 7.0);
		float k = clamp((q.x - 0.22) / 0.6, 0.0, 1.0);
		float half_ = 0.11 * sqrt(max(k * (1.0 - k), 0.0001)) * 2.0;
		float on = step(0.22, q.x) * step(q.x, 0.82);
		return on * max(max(line(abs(q.y) - half_, 0.028), line(q.y, 0.016)), 0.5 * line(fract(q.x * 14.0 - abs(q.y) * 9.0) - 0.5, 0.12) * step(abs(q.y), half_));
	}
	// The bedroom sky: a crescent in the middle, stars turning round it.
	float moon = drawn(crescent(mat2(vec2(0.92, 0.39), vec2(-0.39, 0.92)) * p + vec2(0.05, 0.0), 0.34));
	float near = drawn(star(fold(r, a + 0.05 * t, 7.0) - vec2(0.56, 0.0), 0.10));
	float far = drawn(star(fold(r, a + 0.05 * t + 0.4488, 7.0) - vec2(0.75, 0.0), 0.065));
	float strings = 0.35 * line(fold(r, a + 0.05 * t, 7.0).y, 0.010) * step(0.40, r) * step(r, 0.47);
	return moon + near + far + strings;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
