shader_type canvas_item;
// Eye Of The Storm's kill effect: storm cloud turns round the edges of the
// screen, with thin curls of wind and falling rain in it, and the sky in the
// middle stays clear.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 SHADE = vec3(0.20, 0.26, 0.42);
const vec3 LIT = vec3(0.90, 0.95, 1.0);
const vec3 SKY = vec3(0.46, 0.74, 1.0);

float cloud(vec2 p) {
	return noise(p) * 0.52 + noise(p * 2.1 + 3.7) * 0.30 + noise(p * 4.4 + 8.1) * 0.18;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	vec2 way = normalize(spot(UV) + vec2(1e-5));
	// The whole wall turns, faster near the eye.
	float turn = t * 1.1 + 0.8 * (1.0 - r);
	vec2 ring = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * way;
	vec2 at = ring * 3.4 + vec2(r * 2.2, -r * 1.6);
	float c = cloud(at);
	float up = cloud(at + ring * 0.22 + vec2(0.0, 0.12));
	float close = smoothstep(0.0, 0.25, t);
	float wall = mix(1.10, 0.80, close);
	float body = smoothstep(wall - 0.05, wall + 0.12, r + 0.34 * (c - 0.5));
	float light = clamp(0.45 + 3.0 * (c - up) + 0.5 * (c - 0.45), 0.0, 1.0);
	vec3 col = mix(SHADE, LIT, light);
	// The rim of the eye catches the light of the clear sky.
	float rim = body * (1.0 - smoothstep(wall + 0.02, wall + 0.16, r + 0.34 * (c - 0.5)));
	col = mix(col, vec3(1.0), rim * 0.55) + SKY * rim * 0.25;
	// Threads of wind that race round with it.
	float a = atan(way.y, way.x);
	float wind = 0.0;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float lane = 0.86 + 0.05 * fi + 0.012 * sin(a * 3.0 + fi * 2.0);
		float run = fract((a + turn * (2.2 + 0.5 * fi)) / 6.2831853 + fi * 0.37);
		wind += (1.0 - smoothstep(0.0, 0.006, abs(r - lane))) * smoothstep(0.55, 1.0, run);
	}
	// Rain, slanting past the edge.
	vec2 g = vec2((UV.x * aspect + UV.y * 0.18) * 46.0, UV.y * 5.0 - t * 9.0);
	float drop = hash(floor(g));
	float rain = step(0.80, drop) * (1.0 - smoothstep(0.03, 0.12, abs(fract(g.x) - 0.5))) * smoothstep(0.0, 0.7, fract(g.y));
	float a_ = frame(max(body * 0.85, max(wind * 0.8, rain * 0.45)), UV);
	col = mix(col, vec3(1.0), clamp(wind + rain * 0.5, 0.0, 1.0));
	COLOR = vec4(min(col, vec3(1.0)) * a_, a_);
}
