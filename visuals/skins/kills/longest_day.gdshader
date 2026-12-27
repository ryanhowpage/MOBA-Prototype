shader_type canvas_item;
// Longest Day's kill effect: day fills the left edge of the screen and night
// the right, each laid in tiles that turn over one by one.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

void fragment() {
	vec2 p = spot(UV);
	vec2 q = UV * 2.0 - 1.0;
	float r = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	vec2 g = p * 5.2;
	vec2 cell = floor(g);
	vec2 c = fract(g) - 0.5;
	float h = hash(cell);
	vec2 mid = (cell + 0.5) / 5.2 / vec2(aspect, 1.0);
	float far = pow(pow(abs(mid.x), 4.0) + pow(abs(mid.y), 4.0), 0.25);
	// A tile turns over when its time comes: the outer ones first.
	float turn = smoothstep(0.0, 0.16, t - 0.22 * (1.0 - clamp((far - 0.7) / 0.4, 0.0, 1.0)) - 0.06 * h);
	float wide = max(abs(cos((1.0 - turn) * 1.5707963)), 0.02);
	vec2 d = abs(vec2(c.x / wide, c.y));
	float body = (1.0 - smoothstep(0.42, 0.46, max(d.x, d.y))) * (1.0 - smoothstep(0.62, 0.68, d.x + d.y)) * step(0.02, turn);
	float edge = body * smoothstep(0.36, 0.42, max(max(d.x, d.y), d.x + d.y - 0.22));
	vec2 e = vec2(c.x / wide, c.y);
	float len = length(e);
	float day = step(mid.x, 0.0);
	float a = atan(e.y, e.x);
	// Gold with a sun cut in it; deep blue with a star.
	vec3 gold = mix(vec3(0.88, 0.52, 0.12), vec3(1.0, 0.80, 0.36), h);
	float sun = (1.0 - smoothstep(0.10, 0.12, len)) + smoothstep(0.3, 0.1, abs(fract(a / 6.2831853 * 8.0) - 0.5)) * smoothstep(0.15, 0.17, len) * (1.0 - smoothstep(0.26, 0.30, len));
	gold = mix(gold, vec3(1.0, 0.96, 0.80), clamp(sun, 0.0, 1.0));
	vec3 night = mix(vec3(0.08, 0.07, 0.28), vec3(0.24, 0.20, 0.58), h);
	float star = exp(-abs(e.x) * 30.0 - abs(e.y) * 7.0) + exp(-abs(e.y) * 30.0 - abs(e.x) * 7.0);
	night = mix(night, vec3(0.95, 0.95, 1.0), clamp(star * 1.2, 0.0, 1.0));
	vec3 col = mix(night, gold, day);
	col = mix(col, mix(vec3(0.62, 0.58, 0.95), vec3(1.0, 0.92, 0.66), day), edge * 0.7);
	// Soft light of each half behind its tiles.
	float glow = smoothstep(0.80, 1.05, r) * 0.45;
	vec3 air = mix(vec3(0.16, 0.12, 0.42), vec3(1.0, 0.66, 0.24), smoothstep(0.08, -0.08, q.x));
	float al = max(body * 0.85, glow);
	al = frame(al * smoothstep(0.02, 0.16, abs(q.x)), UV);
	COLOR = vec4(min(mix(air, col, body), vec3(1.0)) * al, al);
}
