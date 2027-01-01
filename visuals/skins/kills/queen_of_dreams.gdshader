shader_type canvas_item;
// Queen Of Dreams' kill: a child's theater. Paper clouds slide in from the
// wings, and a crescent moon and stars come down on strings from above.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.16, 0.10, 0.32);
const vec3 VIOLET = vec3(0.42, 0.29, 0.70);
const vec3 LILAC = vec3(0.76, 0.66, 0.95);
const vec3 CREAM = vec3(1.0, 0.96, 0.88);
const vec3 GOLD = vec3(1.0, 0.87, 0.58);

// Height of a paper cloud's edge over x: a row of round heads.
float heads(float x, float wide, float seed) {
	float n = floor(x / wide + 0.5);
	float best = -1.0;
	for (float i = -1.0; i <= 1.0; i += 1.0) {
		float c = (n + i) * wide;
		float r = wide * (0.55 + 0.35 * hash(vec2(n + i, seed)));
		float k = r * r - (x - c) * (x - c);
		best = max(best, sqrt(max(k, 0.0001)) + wide * 0.3 * hash(vec2(n + i, seed + 5.0)));
	}
	return best;
}

float star(vec2 p, float r) {
	float w = 1.2566371;
	float a = atan(p.x, p.y);
	float k = mod(a + w * 0.5, w) - w * 0.5;
	vec2 q = vec2(cos(k), abs(sin(k))) * length(p);
	vec2 dip = vec2(0.809, 0.588) * r * 0.46;
	vec2 e = dip - vec2(r, 0.0);
	return (q.x - r) * -e.y / length(e) * -1.0 + q.y * e.x / length(e) * -1.0;
}

void fragment() {
	vec2 p = spot(UV);
	float in_ = 1.0 - pow(1.0 - clamp(t / 0.28, 0.0, 1.0), 3.0);
	float out_ = smoothstep(0.7, 1.0, t);
	vec3 col = NIGHT;
	float a = 0.0;

	// Night behind it all, at the very edge.
	float rim = min(aspect - abs(p.x), 1.0 - abs(p.y));
	a = exp(-rim * 5.0) * 0.75;

	// Things on strings from the top: a crescent in the middle, stars beside it.
	for (int i = 0; i < 9; i++) {
		float n = float(i) - 4.0;
		float x = n * aspect * 0.205 + 0.05 * hash(vec2(n, 2.0));
		float low = (i == 4 ? 0.16 : 0.08 + 0.15 * hash(vec2(n, 7.0)));
		float drop = mix(-0.35, low, clamp(in_ * 1.12 - 0.10 * hash(vec2(n, 4.0)), 0.0, 1.0)) - 0.4 * out_;
		vec2 at = vec2(x + 0.012 * sin(t * 7.0 + n * 2.0), -1.0 + drop);
		vec2 q = p - at;
		float d;
		if (i == 4) {
			float r = 0.115;
			d = max(length(q) - r, r * 0.80 - length(q - vec2(r * 0.42, -r * 0.1)));
		} else {
			d = star(vec2(q.x, -q.y), 0.060 + 0.022 * hash(vec2(n, 9.0)));
		}
		float string_ = smoothstep(0.004, 0.001, abs(q.x)) * step(q.y, -0.04);
		float body = smoothstep(0.004, -0.004, d);
		float halo = exp(-max(d, 0.0) * 14.0) * 0.5;
		col = mix(col, LILAC, max(halo, string_ * 0.8) * (1.0 - body));
		col = mix(col, i == 4 ? GOLD : CREAM, body);
		a = max(a, max(body, max(string_ * 0.7, halo)));
	}

	// Three rows of paper clouds from each side, and along the bottom.
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		float s = sign(p.x);
		float come = mix(-0.45, 0.0, clamp(in_ * 1.25 - 0.12 * f, 0.0, 1.0)) - 0.45 * out_;
		float side = aspect - abs(p.x) - (0.24 - 0.075 * f + 0.10 * p.y + come);
		float lap = heads(p.y + f * 0.13 + s * 0.05, 0.24 - 0.03 * f, f * 3.0 + s) * 0.62 - side - 0.03;
		float floor_ = 1.0 - p.y - (0.10 - 0.035 * f + come * 0.6 + 0.05 * abs(p.x));
		lap = max(lap, heads(p.x + f * 0.11, 0.27 - 0.03 * f, f * 5.0 + 1.0) * 0.60 - floor_ - 0.03);
		float body = smoothstep(0.0, 0.006, lap);
		float lip = smoothstep(0.022, 0.012, lap) * body;
		vec3 paper = i == 0 ? LILAC : (i == 1 ? VIOLET : vec3(0.27, 0.18, 0.50));
		// A soft shadow of each row on the one behind it.
		col *= 1.0 - 0.35 * exp(-max(-lap, 0.0) * 30.0) * (1.0 - body);
		col = mix(col, mix(paper * 0.93, mix(paper, CREAM, 0.6), lip), body);
		a = max(a, body);
	}
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
