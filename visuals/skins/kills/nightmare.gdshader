shader_type canvas_item;
// Nightmare's kill: the edges of the screen go dark, dozens of eyes open in
// there, look at the fight, and close.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DARK = vec3(0.018, 0.010, 0.045);
const vec3 VIOLET = vec3(0.16, 0.11, 0.34);
const vec3 GOLD = vec3(1.0, 0.80, 0.32);

// The eyes of one size: color and how solid.
vec4 eyes(vec2 p, float s, float seed) {
	vec2 g = p * s + seed;
	vec2 c = floor(g);
	float h = hash(c + seed);
	vec2 q = fract(g) - 0.5 - (vec2(hash(c + 1.3), hash(c + 5.1)) - 0.5) * 0.18;
	// Its middle on the screen, to look inward from.
	vec2 home = (c + 0.5 - seed) / s;
	float wake = 0.04 + 0.26 * hash(c + 2.0);
	float lid = smoothstep(wake, wake + 0.12, t) * (1.0 - smoothstep(0.60 + 0.5 * wake, 0.72 + 0.5 * wake, t));
	float turn = 0.5 * (h - 0.5);
	q = vec2(cos(turn) * q.x - sin(turn) * q.y, sin(turn) * q.x + cos(turn) * q.y);
	float open_ = 0.20 * lid * (1.0 - 6.2 * q.x * q.x);
	float white = (1.0 - smoothstep(open_ - 0.02, open_, abs(q.y))) * step(abs(q.x), 0.40) * step(0.005, lid);
	vec2 look = q - normalize(-home + 1e-4) * 0.05;
	float iris = 1.0 - smoothstep(0.115, 0.13, length(look));
	float slit = 1.0 - smoothstep(0.012, 0.03, abs(look.x) + 0.10 * abs(look.y));
	vec3 col = mix(vec3(0.90, 0.86, 1.0), GOLD, iris);
	col = mix(col, vec3(0.02, 0.0, 0.04), slit * iris);
	return vec4(col, white * step(0.30, h));
}

void fragment() {
	vec2 p = spot(UV);
	float mist = noise(p * 2.6 + vec2(t * 0.8, 0.0)) * 0.65 + noise(p * 6.0 - vec2(0.0, t * 1.2)) * 0.35;
	vec3 col = mix(DARK, VIOLET, smoothstep(0.45, 0.85, mist));
	vec4 big = eyes(p, 3.1, 11.0);
	vec4 small = eyes(p + 0.13, 6.3, 23.0);
	col = mix(col, small.rgb * 0.8, small.a);
	col = mix(col, big.rgb, big.a);
	COLOR = vec4(col, frame(max(0.50 + 0.35 * mist, max(big.a, small.a)), UV));
}
