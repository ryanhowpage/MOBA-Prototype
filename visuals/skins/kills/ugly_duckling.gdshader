shader_type canvas_item;
// Ugly Duckling's kill: white and gold feathers sweep in along both sides of
// the screen, close for a moment and part like curtains.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DUSK = vec3(0.36, 0.30, 0.50);
const vec3 WHITE = vec3(1.0, 0.98, 0.96);
const vec3 SHADE = vec3(0.76, 0.72, 0.84);
const vec3 GOLD = vec3(1.0, 0.84, 0.48);
const vec3 AMBER = vec3(0.80, 0.55, 0.20);

// One feather hanging from `root` along `way`: how much of it covers p, and in
// `f` where on it p lies (across -1..1, along 0..1).
float feather(vec2 p, vec2 root, float turn, float long_, float wide, out vec2 f) {
	vec2 q = p - root;
	float c = cos(turn);
	float s = sin(turn);
	q = vec2(q.x * c + q.y * s, q.y * c - q.x * s);
	q.x -= 0.18 * q.y * q.y;
	float k = clamp(q.y / long_, 0.0, 1.0);
	float half_ = wide * pow(max(sin(3.1415927 * pow(max(k, 0.0001), 0.72)), 0.0001), 0.55);
	f = vec2(q.x / max(half_, 0.001), k);
	return smoothstep(0.006, -0.006, abs(q.x) - half_) * step(0.0, q.y) * step(q.y, long_);
}

void fragment() {
	vec2 p = spot(UV);
	float side = sign(p.x);
	vec2 m = vec2(aspect - abs(p.x), p.y);  // x: how far in from the nearer edge
	// In by a quarter of the time, and drawn apart from the middle.
	float in_ = 1.0 - pow(max(1.0 - clamp(t / 0.26, 0.0, 1.0), 0.0001), 3.0);
	float part = smoothstep(0.42, 0.95, t);
	float reach = mix(-0.55, 0.0, in_) - 0.60 * part;
	vec3 col = DUSK;
	float a = exp(-m.x * 5.0) * 0.6 * in_;
	// Two rows from the top edge down each side: gold behind, white in front.
	for (int row = 0; row < 2; row++) {
		for (int i = 0; i < 9; i++) {
			float n = float(i);
			float h = hash(vec2(n, float(row) * 7.0 + side));
			float lift = 0.05 * sin(t * 9.0 + n * 0.9 + float(row));
			vec2 root = vec2(-0.10 + reach * (0.85 + 0.3 * h), -1.12 + n * 0.25 + float(row) * 0.10);
			float turn = -1.02 + 0.10 * n - 0.35 * part + lift;
			float long_ = (row == 0 ? 0.62 : 0.48) * (0.85 + 0.3 * h);
			vec2 f;
			float on = feather(m, root, turn, long_, row == 0 ? 0.075 : 0.085, f);
			if (on > 0.001) {
				float barb = 0.5 + 0.5 * sin((f.y * 46.0 - abs(f.x) * 9.0));
				vec3 low = row == 0 ? AMBER : SHADE;
				vec3 high = row == 0 ? GOLD : WHITE;
				vec3 c = mix(low, high, clamp(0.35 + 0.5 * f.y + 0.18 * barb - 0.25 * abs(f.x), 0.0, 1.0));
				c = mix(c, high, smoothstep(0.10, 0.04, abs(f.x)));
				c *= 1.0 - 0.30 * smoothstep(0.72, 1.0, abs(f.x));
				col = mix(col, c, on);
				a = max(a, on);
			}
		}
	}
	// A little gold dust falling along the edges.
	vec2 g = vec2(m.x, p.y - t * 0.5) * 15.0;
	vec2 id = floor(g);
	vec2 o = fract(g) - 0.5 - (vec2(hash(id), hash(id + 3.0)) - 0.5) * 0.7;
	float dust = smoothstep(0.13, 0.02, length(o)) * step(0.80, hash(id + 9.0)) * exp(-m.x * 2.4);
	col = mix(col, GOLD, dust * (1.0 - a));
	a = max(a, dust);
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
