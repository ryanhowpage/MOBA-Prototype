shader_type canvas_item;
// Binary Star: a gold star and a violet-white one race round the edges of the
// screen in opposite directions, from the bottom up, and meet at the top.

#include "kill_frame.gdshaderinc"

const vec3 GOLD = vec3(1.0, 0.72, 0.24);
const vec3 VIOLET = vec3(0.86, 0.70, 1.0);

// How far round the screen a point is: 0 at the bottom middle, 1 at the top.
float round_(vec2 uv) {
	vec2 q = uv * 2.0 - 1.0;
	return abs(atan(q.x, q.y)) / 3.14159;
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = UV * 2.0 - 1.0;
	float run = smoothstep(0.0, 1.0, clamp(t / 0.5, 0.0, 1.0));
	float side = q.x >= 0.0 ? 1.0 : 0.0;
	float along = round_(UV);
	vec3 mine = mix(VIOLET, GOLD, side);
	// The path they run on: a rounded frame just inside the edge.
	float frame_ = pow(pow(abs(q.x), 6.0) + pow(abs(q.y), 6.0), 1.0 / 6.0);
	float away = abs(frame_ - 0.93);
	float behind = run - along;
	// Its tail burns for a while where it has been.
	float tail = step(0.0, behind) * exp(-behind * 2.4) * smoothstep(0.16, 0.0, away);
	float wisp = 0.65 + 0.5 * noise(vec2(along * 26.0 - t * 14.0 * (side * 2.0 - 1.0), away * 26.0));
	// The star itself.
	float ang = run * 3.14159;
	vec2 way = vec2(sin(ang) * (side * 2.0 - 1.0), cos(ang));
	float far = 0.93 / pow(pow(abs(way.x), 6.0) + pow(abs(way.y), 6.0), 1.0 / 6.0);
	vec2 at = way * far * vec2(aspect, 1.0);
	float d = length(p - at);
	float spin = atan(p.y - at.y, p.x - at.x);
	float ball = smoothstep(0.075, 0.055, d);
	float rays = exp(-d * 9.0) * (0.65 + 0.35 * cos(spin * 8.0 + t * 20.0)) * step(0.05, d);
	// They meet at the top, and it lights the whole edge once.
	float met = smoothstep(0.48, 0.54, t) * (1.0 - smoothstep(0.66, 1.0, t));
	vec2 top = p - vec2(0.0, -0.93);
	float burst = met * (exp(-length(top * vec2(0.45, 1.6)) * 2.6) * 1.3 + 0.28 * smoothstep(0.35, 0.0, away));
	vec3 col = mine * (0.75 + 0.35 * wisp);
	col = mix(col, vec3(1.0, 0.98, 0.94), clamp(ball + burst * 0.8 + tail * tail * 0.4, 0.0, 1.0));
	float gone = 1.0 - smoothstep(0.50, 0.58, t);
	float alpha = tail * wisp * 0.9 + (ball + rays * 0.9) * gone + burst;
	COLOR = vec4(col, frame(alpha, UV));
}
