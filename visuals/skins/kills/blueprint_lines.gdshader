shader_type canvas_item;
// Master Builder's kill: drafting lines rule themselves round the edge of the
// screen, with a castle drawn at each lower corner, and then the paper goes
// (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 PAPER = vec3(0.08, 0.20, 0.50);
const vec3 INK = vec3(0.62, 0.82, 1.0);
const vec3 WHITE = vec3(0.96, 0.98, 1.0);

float stroke(float d, float w) {
	return 1.0 - smoothstep(w, w + 0.004, abs(d));
}

// A line from `a` to `b`, `k` of it ruled so far, with the pencil's light at
// its end in y.
vec2 rule(vec2 p, vec2 a, vec2 b, float w, float k) {
	k = clamp(k, 0.0, 1.0);
	vec2 way = b - a;
	float u = dot(p - a, way) / dot(way, way);
	float d = length(p - a - way * clamp(u, 0.0, k));
	float tip = exp(-length(p - a - way * k) * 38.0) * step(0.001, k) * (1.0 - step(1.0, k));
	return vec2((1.0 - smoothstep(w, w + 0.004, d)) * step(0.001, k), tip);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(abs(p.x), p.y); // both sides are drawn at once
	float x = aspect;
	float k = t / 0.45;
	vec2 s = vec2(0.0);
	// The double border: down the sides, then in along the top and bottom.
	s = max(s, rule(q, vec2(x - 0.05, -1.0), vec2(x - 0.05, 1.0), 0.004, k * 1.6));
	s = max(s, rule(q, vec2(x - 0.075, 1.0), vec2(x - 0.075, -1.0), 0.002, k * 1.6 - 0.1));
	s = max(s, rule(q, vec2(x, -0.95), vec2(0.0, -0.95), 0.004, k * 1.4 - 0.2));
	s = max(s, rule(q, vec2(x, 0.95), vec2(0.0, 0.95), 0.004, k * 1.4 - 0.3));
	s = max(s, rule(q, vec2(0.0, -0.925), vec2(x, -0.925), 0.002, k * 1.4 - 0.4));
	// The castle: a tall tower, a low one, and the wall that runs in.
	float c = x - 0.20;
	s = max(s, rule(q, vec2(c - 0.07, 0.95), vec2(c - 0.07, 0.52), 0.003, k * 2.0 - 0.7));
	s = max(s, rule(q, vec2(c + 0.07, 0.95), vec2(c + 0.07, 0.52), 0.003, k * 2.0 - 0.8));
	s = max(s, rule(q, vec2(c - 0.10, 0.52), vec2(c + 0.10, 0.52), 0.003, k * 2.4 - 1.4));
	s = max(s, rule(q, vec2(c - 0.10, 0.52), vec2(c, 0.30), 0.003, k * 2.4 - 1.7));
	s = max(s, rule(q, vec2(c + 0.10, 0.52), vec2(c, 0.30), 0.003, k * 2.4 - 1.7));
	s = max(s, rule(q, vec2(c, 0.30), vec2(c, 0.20), 0.002, k * 2.4 - 2.2));
	float d = c - 0.32;
	s = max(s, rule(q, vec2(d - 0.055, 0.95), vec2(d - 0.055, 0.74), 0.003, k * 2.0 - 0.9));
	s = max(s, rule(q, vec2(d + 0.055, 0.95), vec2(d + 0.055, 0.74), 0.003, k * 2.0 - 1.0));
	s = max(s, rule(q, vec2(d - 0.08, 0.74), vec2(d, 0.62), 0.003, k * 2.4 - 1.7));
	s = max(s, rule(q, vec2(d + 0.08, 0.74), vec2(d, 0.62), 0.003, k * 2.4 - 1.7));
	s = max(s, rule(q, vec2(d - 0.08, 0.74), vec2(d + 0.08, 0.74), 0.003, k * 2.4 - 1.5));
	s = max(s, rule(q, vec2(c - 0.07, 0.82), vec2(d + 0.055, 0.82), 0.003, k * 2.4 - 1.6));
	s = max(s, rule(q, vec2(d - 0.055, 0.86), vec2(0.35, 0.86), 0.003, k * 2.0 - 1.4));
	float done = smoothstep(0.8, 1.2, k);
	// Merlons on the walls, arrow slits, and tick marks along the border.
	float merlons = step(abs(fract(q.x * 12.0) - 0.5), 0.25) * step(0.0, d - 0.06 - q.x) * step(0.35, q.x) * step(abs(q.y - 0.845), 0.012);
	merlons += step(abs(q.x - c), 0.010) * step(abs(q.y - 0.64), 0.035) + step(abs(q.x - d), 0.008) * step(abs(q.y - 0.81), 0.022);
	float ticks = step(abs(fract(q.y * 10.0) - 0.5), 0.02) * step(x - 0.05, q.x) + step(abs(fract(q.x * 10.0) - 0.5), 0.02) * step(0.95, abs(q.y));
	float ink = max(s.x, max(merlons * done, ticks * 0.7 * smoothstep(0.3, 0.8, k)));

	// The paper itself: a grid that spreads from the corners.
	vec2 grid = abs(fract(q * 12.0) - 0.5);
	float squares = stroke(0.5 - max(grid.x, grid.y), 0.03);
	float near = min(x - q.x, 1.0 - abs(q.y));
	float paper = exp(-near * 4.2) * smoothstep(0.0, 0.35, t);
	float solid = step(abs(q.x - c), 0.07) * step(0.52, q.y) + step(abs(q.x - d), 0.055) * step(0.74, q.y);
	solid += step(abs(q.x - c), 0.10 * (q.y - 0.30) / 0.22) * step(0.30, q.y) * step(q.y, 0.52);
	solid = clamp(solid, 0.0, 1.0) * done;
	float alpha = max(paper * (0.72 + 0.28 * squares), solid * 0.8);
	vec3 col = mix(PAPER, INK, squares * 0.35 * (1.0 - solid));
	col = mix(col, vec3(0.30, 0.48, 0.80), solid * 0.7);
	col = mix(col, mix(INK, WHITE, 0.5), ink);
	col = mix(col, WHITE, clamp(s.y, 0.0, 1.0));
	COLOR.rgb = col;
	COLOR.a = frame(max(alpha, max(ink, s.y)), UV);
}
