shader_type canvas_item;
// City That Walks' kill: a city rises along the bottom of the screen and up
// both corners, its windows light one by one, and a train crosses it
// (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.09, 0.08, 0.20);
const vec3 DUSK = vec3(0.24, 0.20, 0.42);
const vec3 LAMP = vec3(1.0, 0.82, 0.46);
const vec3 SKY = vec3(0.62, 0.42, 0.70);

// One row of buildings `wide` across: x how much is covered, y lit window,
// z the edge light.
vec3 row(vec2 p, float wide, float low, float tall, float seed, float up) {
	float n = floor(p.x / wide);
	float x = fract(p.x / wide);
	float side = pow(abs((n + 0.5) * wide) / aspect, 3.0);
	float h = (0.35 + 0.65 * hash(vec2(n, seed))) * tall * (0.6 + 1.5 * side);
	// Each building comes up at its own moment.
	float rise = clamp((up * 1.5 - 0.5 * hash(vec2(n, seed + 2.0))), 0.0, 1.0);
	rise = 1.0 - pow(1.0 - rise, 3.0);
	float top = low - h * rise + 0.12 * (1.0 - rise);
	float inset = step(0.06, x) * step(x, 0.94);
	float body = step(top, p.y) * inset;
	// A water tank, a mast or a stepped roof.
	float kind = hash(vec2(n, seed + 4.0));
	float c = abs(x - 0.5) * wide;
	if (kind < 0.35) {
		body = max(body, step(c, 0.004) * step(top - 0.06, p.y));
	} else if (kind < 0.7) {
		body = max(body, step(c, wide * 0.28) * step(top - 0.030, p.y));
	} else {
		body = max(body, step(c, 0.018) * step(top - 0.045, p.y) * (1.0 - step(top - 0.014, p.y) * step(0.004, abs(c - 0.012))));
	}
	vec2 w = vec2(x * wide, p.y - top - 0.018) / vec2(0.022, 0.030);
	vec2 cell = floor(w);
	vec2 f = fract(w);
	float pane = step(0.25, f.x) * step(f.x, 0.78) * step(0.22, f.y) * step(f.y, 0.75) * step(0.0, cell.y) * step(0.14, x) * step(x, 0.86);
	float who = hash(cell + vec2(n * 7.0, seed));
	float lit = step(who, 0.62) * smoothstep(0.0, 0.03, t - 0.14 - 0.75 * who);
	return vec3(body, pane * lit * step(top, p.y), body * (1.0 - smoothstep(0.0, 0.012, p.y - top)));
}

void fragment() {
	vec2 p = spot(UV);
	float up = clamp(t / 0.42, 0.0, 1.0);
	float from = aspect - abs(p.x);
	vec3 far = row(p, 0.105, 1.0, 0.24, 11.0, up);
	vec3 near = row(p + vec2(0.04, 0.0), 0.15, 1.04, 0.16, 23.0, clamp(up * 1.15, 0.0, 1.0));

	// The glow of the streets behind it all.
	float glow = exp(-(1.0 - p.y) * 5.5) * 0.65 + exp(-from * 6.5) * 0.45;
	vec3 col = mix(SKY, LAMP, smoothstep(0.7, 1.0, p.y) * 0.5);
	float alpha = glow * smoothstep(0.0, 0.3, t);
	col = mix(col, DUSK + SKY * far.z * 0.4, far.x);
	col = mix(col, LAMP * 0.92, far.y);
	alpha = max(alpha, far.x);
	col = mix(col, NIGHT + SKY * near.z * 0.6, near.x);
	col = mix(col, LAMP, near.y);
	alpha = max(alpha, near.x);

	// The elevated line, and the train on it.
	float y = p.y - 0.915;
	float rail = step(abs(y), 0.007) + step(abs(fract(p.x * 5.0) - 0.5), 0.02) * step(0.0, y);
	rail *= smoothstep(0.25, 0.45, up);
	col = mix(col, NIGHT * 0.6, clamp(rail, 0.0, 1.0));
	alpha = max(alpha, clamp(rail, 0.0, 1.0));
	float at = p.x - mix(-aspect - 0.9, aspect + 0.2, clamp((t - 0.10) / 0.8, 0.0, 1.0));
	float car = fract(at / 0.22);
	float train = step(0.0, at) * step(at, 0.66) * step(-0.052, y) * step(y, -0.007) * step(0.03, car) * step(car, 0.97);
	float seats = train * step(abs(y + 0.033), 0.010) * step(0.3, fract(car * 6.0));
	col = mix(col, vec3(0.44, 0.38, 0.62), train);
	col = mix(col, vec3(1.0, 0.94, 0.76), seats);
	alpha = max(alpha, train);
	COLOR.rgb = col;
	COLOR.a = frame(alpha, UV);
}
