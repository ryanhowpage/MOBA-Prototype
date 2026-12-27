shader_type canvas_item;
// Torchbearer: a gold laurel wreath runs round the edge of the screen, both
// ways from the bottom, and its leaves catch fire one after another.

#include "kill_frame.gdshaderinc"

const vec3 GOLD = vec3(0.86, 0.56, 0.14);
const vec3 BRIGHT = vec3(1.0, 0.84, 0.42);
const vec3 WHITE = vec3(1.0, 0.98, 0.88);
const vec3 FLAME = vec3(1.0, 0.58, 0.12);

void fragment() {
	vec2 p = spot(UV);
	// The wreath's own shape: a rounded box a little inside the screen.
	vec2 b = vec2(aspect - 0.17, 0.83);
	float corner = 0.55;
	vec2 q = abs(p) - b + corner;
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	// How far round it is, 0 at the bottom and 1 at the top.
	float a = atan(abs(p.x) / aspect, p.y);
	float u = a / PI;
	float grown = smoothstep(0.0, 0.05, 1.06 * smoothstep(0.0, 0.34, t) - u);
	float lit = smoothstep(0.0, 0.18, 1.3 * smoothstep(0.18, 0.62, t) - u);

	float n = 21.0;
	float leaves = 0.0;
	float vein = 0.0;
	for (int i = 0; i < 2; i++) {
		// One row leans inward, the other outward.
		float s = i == 0 ? 1.0 : -1.0;
		float k = u * n + 0.5 * float(i);
		float along = (fract(k) - 0.5) * 0.205;
		vec2 v = vec2(along, d - s * 0.045);
		v = mat2(vec2(0.80, -0.60 * s), vec2(0.60 * s, 0.80)) * v;
		float bulge = 0.036 * sqrt(max(1.0 - pow(v.x / 0.092, 2.0), 0.0)) * (1.0 - 3.0 * v.x);
		leaves = max(leaves, smoothstep(0.004, -0.002, abs(v.y) - bulge) * step(abs(v.x), 0.092));
		vein = max(vein, smoothstep(0.006, 0.0, abs(v.y)) * step(abs(v.x), 0.075));
	}
	float stem = smoothstep(0.010, 0.004, abs(d));
	float wreath = max(leaves, stem) * grown;

	// Flames that stand up off the lit leaves.
	float lick = noise(vec2(p.x * 9.0, p.y * 5.0 + t * 9.0)) * 0.6 + noise(vec2(p.x * 19.0, p.y * 9.0 + t * 15.0)) * 0.4;
	float fire = lit * smoothstep(0.24, 0.0, abs(d) - 0.10 * lick) * smoothstep(0.34, 0.72, lick + 0.25 * lit);

	vec3 col = mix(GOLD, BRIGHT, clamp(vein * 0.7 + 0.5 * lit, 0.0, 1.0));
	col = mix(col, WHITE, 0.55 * lit * leaves);
	col = mix(mix(FLAME, BRIGHT, fire * 0.7), col, wreath);
	COLOR = vec4(col, frame(max(wreath, 0.80 * fire), UV));
}
