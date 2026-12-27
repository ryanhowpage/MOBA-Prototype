shader_type spatial;
// Thirteenth Moon's ground patterns: her phases, and the moon lying in night water.
// Pattern numbers follow `grounds` in wane.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"
#define KIT_PAINT

// `n` copies of the space round the middle, each with +Y outward.
vec2 petal(float r, float a, float n) {
	float slice = 6.2831853 / n;
	float b = mod(a, slice) - slice * 0.5;
	return vec2(sin(b), cos(b)) * r;
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How lit the moon `size` in radius is at `p`, `k` round its month (0 to 1).
float lit(vec2 p, float size, float k) {
	p /= size;
	float disc = 1.0 - smoothstep(0.96, 1.0, length(p));
	float limb = sqrt(max(1.0 - p.y * p.y, 0.0));
	float edge_ = cos(k * 6.2831853) * limb;
	float on = k < 0.5 ? smoothstep(edge_ - 0.04, edge_ + 0.04, p.x) : smoothstep(edge_ - 0.04, edge_ + 0.04, -p.x);
	return disc * on;
}

float month(float r, float a, float t, float far, float size) {
	float turn = a - t * 0.12;
	vec2 q = petal(r, turn, 8.0) - vec2(0.0, far);
	float k = mod(floor(turn / 0.7853982), 8.0) / 8.0;
	return lit(q, size, k) + 0.8 * line(length(q) - size, 0.014);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return 0.9;
	}
	if (pattern == 2) {
		// It fills as the star falls.
		return lit(p, 0.46, 0.5 * clamp(progress, 0.02, 1.0)) + line(r - 0.47, 0.02) + 0.5 * line(r - 0.66, 0.014);
	}
	if (pattern == 3) {
		return month(r, a, t, 0.62, 0.12) + line(r - 0.34, 0.02);
	}
	return month(r, a, t, 0.52, 0.11);
}

vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 1) {
		return col;
	}
	vec2 p = vec2(cos(a), sin(a)) * r;
	vec2 w = p + 0.014 * vec2(sin(p.y * 22.0 + t * 1.4), cos(p.x * 18.0 - t * 1.1));
	// The month goes by in the water.
	float moon = lit(w, 0.42, fract(t * 0.16 + 0.1));
	float rim = line(length(w) - 0.42, 0.02);
	float glint = smoothstep(0.80, 1.0, sin(p.y * 34.0 + 5.0 * soft(p * 4.0) + t * 1.6)) * smoothstep(0.42, 0.6, r) * soft(p * 6.0 + t * 0.2);
	float ring = line(fract(r * 3.2 - t * 0.22) - 0.5, 0.07) * smoothstep(0.45, 0.55, r) * smoothstep(0.9, 0.6, r);
	vec3 deep = mix(vec3(0.012, 0.020, 0.075), vec3(0.035, 0.060, 0.170), soft(p * 2.4 + t * 0.06));
	return deep + vec3(0.62, 0.75, 1.0) * (glint * 0.5 + ring * 0.28 + rim * 0.5) + moon * mix(vec3(0.86, 0.91, 1.0), vec3(0.52, 0.62, 0.86), smoothstep(0.45, 0.75, soft(w * 5.0 + 3.0))) * 0.8;
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
