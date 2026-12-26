shader_type canvas_item;
// Thing In The Walls' kill: small doors round the edge of the screen open a
// crack, and something looks out.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 WALL = vec3(0.13, 0.10, 0.24);
const vec3 GLOW = vec3(1.0, 0.86, 0.54);

vec3 paint(float n) {
	int k = int(mod(n, 4.0));
	return k == 0 ? vec3(0.31, 0.53, 0.78) : (k == 1 ? vec3(0.90, 0.70, 0.24) : (k == 2 ? vec3(0.48, 0.36, 0.78) : vec3(0.24, 0.60, 0.66)));
}

void fragment() {
	vec2 p = spot(UV);
	// Which wall: 0 the sides, 1 top and bottom. `q` is along it and in from it.
	float side = step(0.69, abs(p.y));
	float along = mix(p.y, p.x, side);
	float deep = mix(aspect - abs(p.x), 1.0 - abs(p.y), side);
	float gap = 0.30;
	float every = mix(0.345, gap, side);
	float n = floor(along / every);
	float seed = hash(vec2(n, side * 3.0 + (mix(p.x, p.y, side) > 0.0 ? 1.0 : 0.0)));
	// Every door stands upright, whichever wall it is in.
	float mid = fract(along / every) - 0.5;
	float off = (deep - 0.155) / gap;
	vec2 q = mix(vec2(off, mid * every / gap), vec2(mid, off * -sign(p.y)), side);
	vec2 half_ = vec2(0.30, 0.40);
	vec2 b = abs(q) - half_;
	float box = max(b.x, b.y);
	float inside = 1.0 - smoothstep(-0.01, 0.01, box);
	float trim = 1.0 - smoothstep(0.03, 0.045, abs(box - 0.03));
	float wake = 0.05 + 0.22 * seed;
	float open_ = smoothstep(wake, wake + 0.16, t) * (1.0 - smoothstep(0.62 + 0.1 * seed, 0.72 + 0.1 * seed, t));
	// The leaf swings away and leaves a gap along one side.
	float slot = half_.x - 2.0 * half_.x * 0.62 * open_;
	float leaf = step(q.x, slot);
	vec2 pan = abs(vec2(q.x / max(slot + half_.x, 0.01) * 0.6 + 0.0, abs(q.y) - 0.19)) - vec2(0.17, 0.13);
	vec3 door = paint(n + 2.0 * side + 8.0) * (0.86 - 0.22 * step(max(pan.x, pan.y), 0.0)) * (1.0 - 0.35 * open_);
	// In the gap: the dark, and two round eyes.
	vec2 e = q - vec2(half_.x - 0.19, 0.06);
	float ball = 1.0 - smoothstep(0.050, 0.062, length(vec2(abs(e.x) - 0.075, e.y)));
	vec3 dark = vec3(0.02, 0.01, 0.05) + GLOW * 0.30 * exp(-abs(q.x - slot) * 14.0) * open_;
	dark = mix(dark, vec3(1.0, 0.97, 0.86), ball * smoothstep(0.55, 0.95, open_));
	vec3 col = mix(dark, door, leaf);
	float knob = 1.0 - smoothstep(0.028, 0.04, length(q - vec2(slot - 0.07, 0.0)));
	col = mix(col, GLOW, knob);
	// The wallpaper between: crayon scrawl.
	float scrawl = smoothstep(0.10, 0.02, abs(fract(along * 9.0 + 0.6 * sin(deep * 40.0)) - 0.5) * 0.5) * 0.35;
	vec3 wall = mix(WALL, vec3(0.62, 0.50, 1.0), scrawl);
	col = mix(wall, col, inside);
	col = mix(col, vec3(0.93, 0.89, 0.80), trim);
	COLOR = vec4(col, frame(mix(0.55 + 0.2 * scrawl, 0.85, max(inside, trim)), UV));
}
