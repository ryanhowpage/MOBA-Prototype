shader_type canvas_item;
// Ghost Fleet: three ghost ships sail along the bottom of the screen in green
// mist.

#include "kill_frame.gdshaderinc"

const vec3 MIST = vec3(0.30, 0.62, 0.54);
const vec3 HULL = vec3(0.08, 0.30, 0.27);
const vec3 SAIL = vec3(0.72, 0.98, 0.89);
const vec3 LAMP = vec3(1.0, 0.93, 0.70);

float box(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	return smoothstep(0.010, -0.010, max(d.x, d.y));
}

// A square sail full of wind: `w` wide and `h` high, hung from `top`.
float sail(vec2 p, vec2 top, float w, float h) {
	float v = (p.y - top.y) / h;
	if (v < 0.0 || v > 1.0) {
		return 0.0;
	}
	float x = p.x - top.x - 0.16 * w * sin(3.14159 * v);
	return smoothstep(0.012, -0.004, abs(x) - w * (0.42 + 0.10 * v));
}

// One ship `s` big with its waterline at `at`. x: hull, y: sails, z: lamps.
vec3 ship(vec2 p, vec2 at, float s) {
	vec2 q = (p - at) / s;
	if (abs(q.x) > 0.85 || q.y > 0.2 || q.y < -0.95) {
		return vec3(0.0);
	}
	float deck = -0.17 - 0.16 * q.x * q.x - 0.05 * step(q.x, -0.42);
	float side = 0.62 - 0.35 * max(q.y + 0.17, 0.0) - 0.10 * step(q.x, 0.0);
	float hull = smoothstep(deck - 0.01, deck + 0.01, q.y) * step(q.y, 0.05) * smoothstep(0.01, -0.01, abs(q.x) - side);
	hull = max(hull, smoothstep(0.016, 0.006, abs(q.y + 0.24 + 0.42 * (q.x - 0.55))) * step(0.52, q.x) * step(q.x, 0.84));
	float cloth = 0.0;
	for (int i = 0; i < 3; i++) {
		float x = -0.36 + 0.36 * float(i);
		float tall = i == 1 ? 0.78 : 0.64;
		hull = max(hull, box(q, vec2(x, -0.17 - tall * 0.5), vec2(0.010, tall * 0.5)));
		cloth = max(cloth, max(sail(q, vec2(x, -0.15 - tall), 0.26, tall * 0.40), sail(q, vec2(x, -0.12 - tall * 0.56), 0.32, tall * 0.42)));
	}
	float lamps = smoothstep(0.035, 0.0, length(q - vec2(-0.56, -0.32))) + smoothstep(0.018, 0.004, length(vec2((fract(q.x * 7.0) - 0.5) / 7.0, q.y + 0.09))) * step(abs(q.x), 0.42);
	return vec3(hull, cloth, clamp(lamps, 0.0, 1.0));
}

void fragment() {
	vec2 p = spot(UV);
	vec3 all = vec3(0.0);
	float go = t * 0.55;
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		vec2 at = vec2((n - 1.0) * aspect * 0.62 - 0.30 + go * (0.8 + 0.25 * n), 0.90 + 0.03 * mod(n, 2.0) + 0.012 * sin(t * 9.0 + n * 2.0));
		all = max(all, ship(p, at, 0.40 + 0.09 * mod(n + 1.0, 2.0)));
	}
	float fog = noise(vec2(p.x * 2.2 - t * 1.6, p.y * 5.0)) * 0.6 + noise(vec2(p.x * 5.5 + t * 1.2, p.y * 9.0 + 4.0)) * 0.4;
	float low = smoothstep(0.52, 1.0, p.y) * (0.35 + 0.75 * fog);
	vec3 col = mix(MIST, HULL, all.x);
	col = mix(col, SAIL * (0.82 + 0.18 * fog), all.y);
	// The mist lies over their waterline.
	float veil = smoothstep(0.86, 1.0, p.y + 0.12 * fog);
	col = mix(col, MIST * (0.75 + 0.5 * fog), 0.75 * veil);
	col = mix(col, LAMP, all.z * (1.0 - veil));
	float a = max(low, max(all.x * 0.80, max(all.y * 0.72, all.z)));
	COLOR = vec4(col, frame(a, UV));
}
