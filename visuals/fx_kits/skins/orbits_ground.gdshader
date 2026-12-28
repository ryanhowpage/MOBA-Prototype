shader_type spatial;
// The ground patterns of the Orbits skins, five for each: Chain Reaction 0 to
// 4, Still Point 5 to 9, Galaxy Eater 10 to 14, Black Heart 15 to 19 and One
// Giant Leap 20 to 25, in the order of `grounds` in each Voyager's own kit.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float dot_at(vec2 p, vec2 c, float size) {
	return 1.0 - smoothstep(size - 0.025, size, length(p - c));
}

// `n` blocks on a ring `far` out, each `wide` of its place and `deep` thick.
float blocks(float r, float a, float far, float n, float wide, float deep, float turn) {
	float s = fract((a + turn) / 6.2831853 * n);
	return step(abs(s - 0.5), wide * 0.5) * (1.0 - smoothstep(deep - 0.015, deep, abs(r - far)));
}

// A planet on its ring: it glides on more slowly the fuller the warning is.
float orbit(vec2 p, float r, float far, float start, float size) {
	float left = 1.0 - clamp(progress, 0.0, 1.0);
	float a = start - 3.4 * left * left;
	return 0.6 * line(r - far, 0.018) + dot_at(p, far * vec2(cos(a), sin(a)), size);
}

float spiral(float r, float a, float arms, float turn) {
	return pow(max(0.5 + 0.5 * cos(arms * (a - 2.2 * log(max(r, 0.04) / 0.3) + turn)), 0.0001), 3.0);
}

float chain(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return blocks(r, a, 0.30, 7.0, 0.5, 0.05, 1.6 * t) + blocks(r, a, 0.52, 11.0, 0.5, 0.055, -1.1 * t) + blocks(r, a, 0.74, 17.0, 0.5, 0.05, 0.8 * t);
	}
	if (pattern == 2) {
		return blocks(r, a, 0.72, 24.0, 0.55, 0.075, 0.45 * t) + line(r - 0.62, 0.02) + blocks(r, a, 0.42, 12.0, 0.35, 0.05, -0.7 * t);
	}
	if (pattern == 4) {
		return blocks(r, a, 0.62, 20.0, 0.6, 0.11, 0.3 * t) + line(r - 0.45, 0.025) + line(r - 0.78, 0.02);
	}
	// A hexagon: the head of a bolt.
	float s = 6.2831853 / 6.0;
	float hex = r * cos(mod(a + 0.4 * t, s) - s * 0.5);
	return line(hex - 0.56, 0.05) + line(r - 0.3, 0.04);
}

float still(vec2 p, float r, float a, float t) {
	float n = pattern == 9 ? 5.0 : pattern == 6 ? 4.0 : 3.0;
	float v = dot_at(p, vec2(0.0), 0.10);
	for (float i = 0.0; i < n; i += 1.0) {
		v = max(v, orbit(p, r, 0.24 + 0.56 * i / (n - 1.0), 1.1 + 2.4 * i, 0.055 + 0.02 * mod(i, 2.0)));
	}
	return v;
}

float feast(vec2 p, float r, float a, float t) {
	float arms = pattern == 14 ? 2.0 : pattern == 12 ? 3.0 : 4.0;
	float v = spiral(r, a, arms, 1.2 * t) * smoothstep(0.24, 0.32, r) * smoothstep(0.95, 0.7, r);
	return v + line(r - 0.25, 0.04);
}

float heart(vec2 p, float r, float a, float t) {
	float bars = pattern == 19 ? 16.0 : 10.0;
	// Straight bars from the rim that the middle pulls askew.
	float lean = pattern == 17 ? -0.5 : 0.7;
	float s = abs(fract((a + lean * (1.0 - r) * (1.0 - r) * 2.0) / 6.2831853 * bars) - 0.5) * r * 6.2831853 / bars;
	float v = (1.0 - smoothstep(0.012, 0.035, s)) * step(0.36, r) * step(r, 0.84);
	v += line(r - 0.30, 0.045) + 0.5 * line(r - 0.36, 0.09);
	return v + 0.6 * line(r - 0.84, 0.025);
}

float leap(vec2 p, float r, float a, float t) {
	if (pattern == 23) {
		return 0.8 * spiral(r, a, 2.0, 0.9 * t) * smoothstep(0.10, 0.18, r) * smoothstep(0.86, 0.6, r) + dot_at(p, vec2(0.0), 0.09) + line(r - 0.80, 0.02);
	}
	// Footprints in a ring, one after the other.
	float n = pattern == 21 ? 8.0 : 6.0;
	float s = 6.2831853 / n;
	float b = a + 0.35 * t;
	b = mod(b, s) - s * 0.5;
	vec2 q = r * vec2(sin(b), cos(b)) - vec2(0.0, 0.58);
	float toe = 1.0 - smoothstep(0.075, 0.095, length((q - vec2(0.08, 0.0)) * vec2(0.68, 1.0)));
	float heel = 1.0 - smoothstep(0.045, 0.06, length(q + vec2(0.10, 0.0)));
	return max(toe, heel) + line(r - 0.36, 0.025);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern < 5) {
		return chain(p, r, a, t);
	}
	if (pattern < 10) {
		return still(p, r, a, t);
	}
	if (pattern < 15) {
		return feast(p, r, a, t);
	}
	return pattern < 20 ? heart(p, r, a, t) : leap(p, r, a, t);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
