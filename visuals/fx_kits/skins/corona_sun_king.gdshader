shader_type spatial;
// Sun Eater's ground patterns. Numbers follow `grounds` in corona_sun_king.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Which star she is: 1 yellow sun, 2 red giant, 3 black hole.
uniform int star = 1;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Granules of a boiling surface: bright cells with darker lanes.
float grains(vec2 p, float t) {
	vec2 drift = vec2(vnoise(p * 0.7 + t * 0.3), vnoise(p * 0.7 - t * 0.26 + 7.0)) * 1.7;
	return smoothstep(0.28, 0.70, 0.55 * vnoise(p * 1.2 + drift) + 0.45 * vnoise(p * 2.8 - drift + t * 0.6));
}

// Streaks that run round and inward, with no seam where the angle wraps.
float falling(vec2 p, float r, float t, float twist) {
	float turn = twist * log(max(r, 0.03)) + t * 0.9;
	vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (p / max(r, 0.001));
	return vnoise(q * 5.0 + vec2(r * 1.4 + t * 1.3)) * 0.6 + vnoise(q * 12.0 - vec2(r * 2.0 + t * 1.8)) * 0.4;
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return 1.0;
	}
	if (pattern == 2) {
		// Where the loop of fire comes down: a ring of rays pointing in at it.
		float ray = abs(fract(a / 6.2831853 * 12.0 + 0.5) - 0.5) * 2.0;
		float len = 0.44 + 0.05 * sin(t * 5.0);
		float wedge = step(len, r) * step(r, 0.74) * step(ray, 0.7 * (r - len) / (0.74 - len));
		return wedge * 0.75 + line(r - 0.26, 0.035) + smoothstep(0.12, 0.0, r) * 0.8;
	}
	if (pattern == 3) {
		// Field lines leaving one pole and coming back at the other.
		float s = abs(sin(a));
		return line(r - 0.80 * s, 0.03) + 0.8 * line(r - 0.58 * s, 0.028) + 0.6 * line(r - 0.36 * s, 0.026);
	}
	if (pattern == 4) {
		// Supernova: all the light around her runs inward.
		float s = falling(p, r, t, 1.6);
		return smoothstep(0.50, 0.78, s) * smoothstep(0.02, 0.30, r) + line(r - 0.15, 0.03);
	}
	return line(r - 0.52 - 0.07 * sin(a * 8.0 + t * 2.0), 0.06);
}

#define KIT_PAINT
vec3 paint(vec3 col, float body, float r, float a, float t) {
	if (pattern != 1) {
		return col;
	}
	// The sunspot: a dark floor, threads combed toward it, a boiling rim.
	vec2 p = r * vec2(cos(a), sin(a));
	vec3 low = star == 2 ? vec3(0.62, 0.20, 0.0) : vec3(0.66, 0.34, 0.01);
	vec3 high = star == 2 ? vec3(1.35, 0.72, 0.16) : star == 3 ? vec3(1.45, 1.10, 0.62) : vec3(1.40, 1.05, 0.28);
	float wave = 0.05 * (vnoise(vec2(cos(a), sin(a)) * 3.0 + t * 0.5) - 0.5);
	float edge = 0.60 + wave;
	float g = grains(p * 6.0, t);
	vec3 rim = mix(low, high, g * g * 0.8 + 0.2 * g);
	float s = falling(p, r, t * (star == 3 ? 1.6 : 0.4), star == 3 ? 2.2 : 0.35);
	vec3 comb = mix(vec3(0.05, 0.014, 0.0), low * 0.62, smoothstep(0.46, 0.76, s));
	vec3 deep = star == 3 ? vec3(0.0) : vec3(0.045, 0.014, 0.004);
	vec3 face = mix(comb, rim, smoothstep(edge, edge + 0.10, r));
	face = mix(deep, face, smoothstep(edge - 0.26, edge - 0.02, r));
	face += high * line(r - edge - 0.05, 0.045) * 0.55;
	if (star == 3) {
		// Light bent round the hole.
		face += high * line(r - 0.27, 0.022) * 0.9;
	}
	return face * (0.55 + 0.45 * body);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
