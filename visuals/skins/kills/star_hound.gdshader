shader_type canvas_item;
// Best Friend's kill: thin lines between stars draw a hound that runs round
// the edges of the screen, and its paw prints stay lit behind it.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 NIGHT = vec3(0.10, 0.12, 0.34);
const vec3 LINE = vec3(0.74, 0.82, 1.0);
const vec3 WARM = vec3(1.0, 0.90, 0.62);

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 ba = b - a;
	return length(p - a - ba * clamp(dot(p - a, ba) / dot(ba, ba), 0.0, 1.0));
}

float dot_(vec2 p, vec2 at, float r) {
	return 1.0 - smoothstep(r * 0.4, r, length(p - at));
}

// The hound running toward +x with its feet down (+y), about 1.5 long.
vec2 hound(vec2 p, float beat) {
	float s = sin(beat);
	vec2 tail = vec2(-0.86, -0.22 - 0.08 * s);
	vec2 hip = vec2(-0.46, -0.04 + 0.05 * s);
	vec2 chest = vec2(0.24, -0.06 - 0.05 * s);
	vec2 head = vec2(0.52, -0.30 - 0.03 * s);
	vec2 nose = vec2(0.80, -0.22 - 0.03 * s);
	vec2 ear = vec2(0.42, -0.46);
	vec2 back = vec2(-0.46 - 0.30 * s, 0.40);
	vec2 back2 = vec2(-0.30 - 0.36 * s, 0.38);
	vec2 fore = vec2(0.26 + 0.38 * s, 0.38);
	vec2 fore2 = vec2(0.14 + 0.30 * s, 0.40);
	float d = min(min(seg(p, tail, hip), seg(p, hip, chest)), min(seg(p, chest, head), min(seg(p, head, nose), seg(p, head, ear))));
	d = min(d, min(min(seg(p, hip, back), seg(p, hip, back2)), min(seg(p, chest, fore), seg(p, chest, fore2))));
	float stars = max(max(max(dot_(p, tail, 0.07), dot_(p, hip, 0.09)), max(dot_(p, chest, 0.09), dot_(p, head, 0.11))), max(dot_(p, nose, 0.07), dot_(p, ear, 0.06)));
	stars = max(stars, max(max(dot_(p, back, 0.06), dot_(p, back2, 0.06)), max(dot_(p, fore, 0.06), dot_(p, fore2, 0.06))));
	return vec2(d, stars);
}

// A point on the rounded track just inside the edge, clockwise from the top.
vec2 track(float way) {
	vec2 d = vec2(sin(way), -cos(way));
	return d * 0.845 / pow(pow(abs(d.x), 8.0) + pow(abs(d.y), 8.0), 0.125) * vec2(aspect, 1.0);
}

float paw(vec2 p) {
	float m = dot_(p * vec2(0.9, 1.1), vec2(-0.12, 0.0), 0.34);
	m = max(m, dot_(p, vec2(0.12, -0.30), 0.16));
	m = max(m, dot_(p, vec2(0.30, -0.11), 0.16));
	m = max(m, dot_(p, vec2(0.30, 0.11), 0.16));
	return max(m, dot_(p, vec2(0.12, 0.30), 0.16));
}

void fragment() {
	vec2 p = spot(UV);
	// Lay the four edges out in one line, clockwise from the top left corner:
	// `along` runs that way and `in_` is how far from the edge.
	float w = aspect * 2.0;
	float l = aspect - p.x, r = p.x + aspect, u = p.y + 1.0, d = 1.0 - p.y;
	float near = min(min(l, r), min(u, d));
	float along;
	if (near == u) { along = p.x + aspect; }
	else if (near == l) { along = w + p.y + 1.0; }
	else if (near == d) { along = w + 2.0 + aspect - p.x; }
	else { along = 2.0 * w + 2.0 + 1.0 - p.y; }
	float whole = 2.0 * w + 4.0;
	float in_ = near;
	float head = whole * smoothstep(0.0, 1.0, clamp(t / 0.8, 0.0, 1.0));

	float a = 0.0;
	vec3 col = NIGHT;
	// A dim night along the edge, with stars in it.
	float night = 1.0 - smoothstep(0.0, 0.34, in_);
	a = night * 0.5;
	vec2 cell = floor(p * 11.0);
	vec2 s = fract(p * 11.0) - 0.5 - (vec2(hash(cell), hash(cell + 4.0)) - 0.5) * 0.7;
	float bits = (1.0 - smoothstep(0.02, 0.09, length(s))) * step(0.70, hash(cell + 9.0)) * night;
	col = mix(col, LINE, bits);
	a = max(a, bits * 0.8);

	// Paw prints, one side and then the other.
	const float STEP = 0.20;
	float n = floor(along / STEP);
	vec2 q = vec2(along - (n + 0.5) * STEP, in_ - 0.10 - 0.055 * mod(n, 2.0)) / 0.085;
	float gone = fract(atan(p.x / aspect, -p.y) / 6.2831853 + 0.125) * whole;
	float shown = smoothstep(0.55, 0.75, head - gone) * exp(-max(head - gone, 0.0) * 0.14);
	float print = paw(q) * shown;
	col = mix(col, WARM, print);
	a = max(a, print * 0.85);

	// The hound itself, on a track that turns the corners with it.
	float way = (head / whole - 0.125) * 6.2831853;
	vec2 at = track(way);
	vec2 dir = normalize(track(way + 0.02) - at);
	vec2 h = p - at;
	h = vec2(dot(h, dir), dot(h, vec2(dir.y, -dir.x))) / 0.29;
	vec2 dog = hound(h, t * 26.0);
	float on = 1.0 - smoothstep(0.80, 0.95, t);
	float line = (1.0 - smoothstep(0.022, 0.05, dog.x)) * on;
	float glow = exp(-dog.x * 6.0) * 0.6 * on;
	col = mix(col, LINE, clamp(max(line, glow), 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.98, 0.90), dog.y * on);
	a = max(a, max(max(line, glow), dog.y * on));
	COLOR.rgb = col;
	COLOR.a = frame(a, UV);
}
