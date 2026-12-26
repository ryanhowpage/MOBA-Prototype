shader_type canvas_item;
// Grand Design's kill: brass gears turn in at the edges, slow down and lock
// together with a small bounce (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 BRASS = vec3(0.86, 0.60, 0.24);
const vec3 LIT = vec3(1.0, 0.90, 0.62);
const vec3 IRON = vec3(0.13, 0.10, 0.12);

// How far the train has turned: fast, slowing, then a click back.
float train() {
	float u = clamp(t / 0.46, 0.0, 1.0);
	return 2.4 * (1.0 - pow(1.0 - u, 2.2)) - 0.06 * sin(clamp((t - 0.46) / 0.12, 0.0, 1.0) * PI);
}

// A gear at `c`, `r` wide with `n` teeth. x is how much of it is here, y how lit.
vec2 gear(vec2 p, vec2 c, float r, float n, float way, float skew) {
	vec2 q = p - c;
	float d = length(q);
	float w = atan(q.y, q.x) + train() * way * 10.0 / n + skew;
	float tooth = smoothstep(-0.35, 0.35, sin(w * n));
	float edge_ = r - 0.050 + 0.050 * tooth;
	float body = 1.0 - smoothstep(edge_ - 0.004, edge_ + 0.004, d);
	// Windows between the spokes.
	float spoke = abs(sin(w * 2.5)) * d;
	float hole = step(r * 0.34, d) * step(d, r * 0.70) * smoothstep(0.050, 0.058, spoke);
	float hub = 1.0 - smoothstep(0.055, 0.060, d);
	body *= 1.0 - hole;
	float light = 0.42 + 0.35 * dot(normalize(q + 1e-4), vec2(-0.6, -0.8)) * smoothstep(r * 0.6, r, d);
	light += 0.45 * (1.0 - smoothstep(0.004, 0.010, abs(d - r * 0.80))) + 0.40 * (1.0 - smoothstep(0.003, 0.010, abs(d - edge_ + 0.008)));
	light += 0.30 * hub + 0.10 * noise(q * 30.0);
	return vec2(body, light);
}

void fragment() {
	vec2 p = spot(UV);
	float in_ = 1.0 - pow(1.0 - clamp(t / 0.24, 0.0, 1.0), 3.0);
	vec2 q = vec2(abs(p.x), p.y);
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec2 out_ = vec2(0.45 * (1.0 - in_), 0.0);
	vec2 best = vec2(0.0);
	// The two sides mirror each other, so they turn opposite ways.
	vec2 g[5];
	g[0] = gear(q, vec2(aspect + 0.04, 0.98) + out_, 0.44, 18.0, side, 0.0);
	g[1] = gear(q, vec2(aspect + 0.10, 0.36) + out_, 0.25, 10.0, -side, 0.3);
	g[2] = gear(q, vec2(aspect + 0.10, -0.24) + out_, 0.38, 15.0, side, 0.1);
	g[3] = gear(q, vec2(aspect - 0.08, -0.86) + out_, 0.30, 12.0, -side, 0.2);
	g[4] = gear(q, vec2(aspect - 0.62, 1.05) + out_.yx, 0.24, 10.0, -side, 0.25);
	for (int i = 0; i < 5; i++) {
		if (g[i].x > best.x) {
			best = g[i];
		}
	}
	// A line of light runs round the rims when they lock.
	float click = smoothstep(0.44, 0.50, t) * (1.0 - smoothstep(0.55, 0.85, t));
	vec3 col = mix(IRON, BRASS, clamp(best.y * 1.25, 0.0, 1.0));
	col = mix(col, LIT, smoothstep(0.62, 1.2, best.y) * (0.55 + 0.45 * click));
	vec2 e = abs(UV * 2.0 - 1.0);
	float shade = 0.60 * smoothstep(0.80, 1.05, max(e.x, e.y));
	float glow = 0.30 * click * smoothstep(0.75, 1.0, max(e.x, e.y));
	COLOR.rgb = mix(mix(IRON * 0.6, LIT, glow), col, best.x);
	COLOR.a = frame(max(best.x, shade), UV);
}
