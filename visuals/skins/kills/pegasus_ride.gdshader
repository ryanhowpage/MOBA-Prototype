shader_type canvas_item;
// Pegasus' kill: a winged horse drawn in gold star lines gallops once round
// the edges of the screen, and the stars it passes stay lit a moment.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.80, 0.50, 0.16);
const vec3 GOLD = vec3(1.0, 0.83, 0.46);
const vec3 WHITE = vec3(1.0, 0.98, 0.90);
// The same horse as the skin's own stars (visuals/fx_kits/skins/wing.gd).
const vec2 STARS[15] = {
	vec2(0.55, 0.27), vec2(0.40, 0.46), vec2(0.27, 0.24), vec2(0.10, 0.16), vec2(-0.12, 0.13),
	vec2(-0.34, 0.16), vec2(-0.58, -0.02), vec2(0.27, -0.02), vec2(0.47, -0.10), vec2(0.42, -0.27),
	vec2(-0.28, -0.08), vec2(-0.44, -0.20), vec2(-0.62, -0.34), vec2(-0.02, 0.42), vec2(-0.30, 0.66)};
const ivec2 LINKS[16] = {
	ivec2(0, 1), ivec2(1, 2), ivec2(2, 3), ivec2(3, 4), ivec2(4, 5), ivec2(5, 6), ivec2(2, 7), ivec2(7, 8),
	ivec2(8, 9), ivec2(7, 10), ivec2(10, 5), ivec2(10, 11), ivec2(11, 12), ivec2(3, 13), ivec2(13, 14), ivec2(14, 4)};

// The horse stands taller than the frame is wide, so its frame reaches a little
// further in; the middle of the screen stays clear.
const float REACH = 1.30;

// A point of its track, near the frame with round corners.
vec2 track(float a) {
	vec2 way = vec2(cos(a) * (aspect - 0.17), sin(a) * 0.83);
	vec2 q = abs(way) / vec2(aspect - 0.17, 0.83) + 0.0001;
	return way / pow(q.x * q.x * q.x * q.x + q.y * q.y * q.y * q.y, 0.25);
}

// Gallop: the legs reach and gather, the wing beats.
vec2 star(int i, float beat) {
	vec2 s = STARS[i];
	if (i == 8 || i == 9) {
		s.x += 0.10 * beat * (i == 9 ? 1.6 : 1.0);
	} else if (i == 11 || i == 12) {
		s.x -= 0.10 * beat * (i == 12 ? 1.6 : 1.0);
	} else if (i == 13 || i == 14) {
		s.y -= 0.10 * beat * (i == 14 ? 1.8 : 1.0);
	}
	return s;
}

void fragment() {
	vec2 p = spot(UV);
	// Up from the bottom left, once round.
	float a = 2.3 - 6.2831853 * smoothstep(-0.16, 0.94, t);
	vec2 at = track(a);
	vec2 way = normalize(track(a - 0.03) - at);
	vec2 up = vec2(way.y, -way.x);
	const float SIZE = 0.40;
	vec2 q = p - at;
	q = vec2(dot(q, way), dot(q, up)) / SIZE;
	q.y += 0.12 + 0.05 * sin(t * 44.0);
	float line = 0.0;
	float light = 0.0;
	if (dot(q, q) < 1.4) {
		float beat = sin(t * 44.0);
		for (int i = 0; i < 16; i++) {
			vec2 b = star(LINKS[i].x, beat);
			vec2 e = star(LINKS[i].y, beat) - b;
			vec2 d = q - b;
			d -= e * clamp(dot(d, e) / dot(e, e), 0.0, 1.0);
			line = max(line, exp(-dot(d, d) * 2600.0) + 0.35 * exp(-dot(d, d) * 260.0));
		}
		for (int i = 0; i < 15; i++) {
			vec2 d = q - star(i, beat);
			light = max(light, exp(-dot(d, d) * 700.0) + 0.6 * exp(-abs(d.x) * 60.0 - abs(d.y) * 12.0) + 0.6 * exp(-abs(d.y) * 60.0 - abs(d.x) * 12.0));
		}
	}
	// The stars along its way: lit as it passes, then out one by one.
	float mine = atan(p.y / 0.83, p.x / (aspect - 0.17));
	float step_ = 6.2831853 / 40.0;
	float trail = 0.0;
	for (int k = -1; k <= 1; k++) {
		float n = floor(mine / step_) + float(k) + 0.5;
		float h = hash(vec2(mod(n, 40.0), 3.0));
		float b = n * step_;
		vec2 d = p - track(b) * (0.94 + 0.13 * h);
		float ago = mod(b - a, 6.2831853);
		float lit = smoothstep(0.0, 0.25, ago) * (1.0 - smoothstep(0.8 + 1.2 * h, 1.4 + 2.2 * h, ago));
		// Nothing is lit before the horse has been there.
		lit *= step(ago, 2.3 - a);
		float big = 1.0 + h;
		trail = max(trail, lit * (exp(-dot(d, d) * 5200.0 / big) + 0.6 * exp(-abs(d.x) * 150.0 - abs(d.y) * 34.0 / big) + 0.6 * exp(-abs(d.y) * 150.0 - abs(d.x) * 34.0 / big)));
	}
	float glow = max(max(line, light), trail);
	vec3 col = mix(DEEP, GOLD, smoothstep(0.05, 0.45, glow));
	COLOR = vec4(mix(col, WHITE, smoothstep(0.7, 1.1, max(light, trail))), frame(glow * 1.6 + 0.05, 0.5 + (UV - 0.5) * REACH));
}
