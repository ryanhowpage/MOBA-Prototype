shader_type spatial;
// Storm Caller's ground patterns: a wet deck that rings with rain, and forked
// light reflected in it. Numbers follow `grounds` in ion_storm_caller.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Their form: 1 kite, 2 storm coat, 3 cloud giant.
uniform int form = 1;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float drops(vec2 p, float t, float size) {
	float sum = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 g = p * size + float(k) * 4.7;
		vec2 c = floor(g);
		float h = hash(c + float(k) * 9.0);
		float u = fract(t * 1.1 + h * 7.0);
		vec2 d = fract(g) - 0.5 - 0.22 * (vec2(hash(c + 2.0), hash(c + 5.0)) - 0.5);
		sum += line(length(d) - 0.36 * u, 0.045) * (1.0 - u) * step(0.2, h);
	}
	return sum;
}

// `count` forks that run out from the middle, redrawn a few times a second.
float forks(float r, float a, float t, float count) {
	float beat = floor(t * 7.0);
	float part = a / 6.2831853 * count;
	float id = floor(part);
	float live = step(0.35, hash(vec2(id, beat)));
	float bend = (noise(vec2(r * 7.0 + id * 13.0, beat)) - 0.5) * 0.7 + (noise(vec2(r * 19.0 + id * 5.0, beat + 3.0)) - 0.5) * 0.3;
	float d = abs(fract(part) - 0.5 - bend) * r * 6.2831853 / count;
	// Halfway out each one splits in two.
	float split = max(r - 0.45, 0.0) * 0.45;
	float d2 = abs(fract(part) - 0.5 - bend * 0.8 - split * count / 6.2831853 / max(r, 0.05)) * r * 6.2831853 / count;
	float lit = line(d, 0.030) + step(0.45, r) * 0.8 * line(d2, 0.024);
	return lit * live * (0.6 + 0.4 * sin(t * 50.0 + id));
}

float puddle(vec2 p, float t) {
	return 0.22 * smoothstep(0.42, 0.60, noise(p * 2.6 + 3.0) + 0.15 * sin(t));
}

float motif(vec2 p, float r, float a, float t) {
	float wet = puddle(p, t) + 0.8 * drops(p, t, 5.0 + float(form));
	if (pattern == 0) {
		return forks(r, a, t, 6.0) + 0.5 * drops(p, t, 6.0);
	}
	if (pattern == 1) {
		return wet + forks(r, a, t, 5.0 + 2.0 * float(form)) * 0.85 + line(r - 0.72 - 0.03 * sin(a * 9.0 + t), 0.03);
	}
	if (pattern == 2) {
		return forks(r, a, t, 12.0);
	}
	if (pattern == 3) {
		return wet + forks(r, a, t, 9.0);
	}
	return forks(r, a, t, 5.0) + line(r - 0.62, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
