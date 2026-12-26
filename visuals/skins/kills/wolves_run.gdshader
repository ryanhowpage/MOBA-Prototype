shader_type canvas_item;
// Wild Hunt: pale wolves run once round the edges of the screen, leaves
// turning in the air behind them.

#include "kill_frame.gdshaderinc"

const vec3 SHADE = vec3(0.14, 0.44, 0.48);
const vec3 PALE = vec3(0.70, 0.96, 0.92);
const vec3 LEAF = vec3(0.92, 0.66, 0.24);

float bone(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 d = b - a;
	float u = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * u) - mix(ra, rb, u);
}

// The outside of a wolf at the gallop toward +X, about 1 unit nose to rump,
// its feet near y = 0.
float wolf(vec2 p, float beat) {
	float s = sin(beat);
	float c = cos(beat);
	p.y -= 0.05 * s;
	float d = bone(p, vec2(-0.30, 0.43), vec2(0.22, 0.46), 0.105, 0.145);
	d = min(d, bone(p, vec2(0.24, 0.50), vec2(0.46, 0.62), 0.115, 0.085));
	d = min(d, bone(p, vec2(0.47, 0.62), vec2(0.68, 0.55), 0.075, 0.028));
	d = min(d, bone(p, vec2(0.42, 0.66), vec2(0.38, 0.79), 0.045, 0.008));
	d = min(d, bone(p, vec2(-0.36, 0.45), vec2(-0.72, 0.40 + 0.06 * c), 0.055, 0.035));
	for (int i = 0; i < 2; i++) {
		float k = 0.10 * float(i);
		vec2 front = vec2(0.22 + 0.30 * s - k, 0.05 + 0.10 * max(c, 0.0));
		vec2 hind = vec2(-0.32 - 0.30 * s - k, 0.05 + 0.10 * max(-c, 0.0));
		d = min(d, bone(p, vec2(0.22 - k * 0.4, 0.40), mix(vec2(0.22, 0.40), front, 0.5) + vec2(-0.05, 0.02), 0.07, 0.042));
		d = min(d, bone(p, mix(vec2(0.22, 0.40), front, 0.5) + vec2(-0.05, 0.02), front, 0.040, 0.026));
		d = min(d, bone(p, vec2(-0.32 - k * 0.4, 0.40), mix(vec2(-0.32, 0.40), hind, 0.5) + vec2(0.06, 0.02), 0.085, 0.045));
		d = min(d, bone(p, mix(vec2(-0.32, 0.40), hind, 0.5) + vec2(0.06, 0.02), hind, 0.042, 0.026));
	}
	return d;
}

void fragment() {
	vec2 p = spot(UV);
	vec2 in_ = vec2(aspect, 1.0) - abs(p);
	float whole = 4.0 * (aspect + 1.0);
	float body = 0.0;
	float rim = 0.0;
	float wake = 0.0;
	// Each edge is a straight run, feet to the outside. They go round once.
	for (int e = 0; e < 4; e++) {
		bool flat_ = e % 2 == 0;
		float d = flat_ ? (e == 0 ? p.y + 1.0 : 1.0 - p.y) : (e == 1 ? aspect - p.x : p.x + aspect);
		if (d > 0.46) {
			continue;
		}
		float along = e == 0 ? p.x + aspect : (e == 1 ? p.y + 1.0 : (e == 2 ? aspect - p.x : 1.0 - p.y));
		float base = e == 0 ? 0.0 : (e == 1 ? 2.0 * aspect : (e == 2 ? 2.0 * aspect + 2.0 : 4.0 * aspect + 2.0));
		// Only the nearer edge draws a corner.
		if ((flat_ ? in_.y > in_.x : in_.x >= in_.y)) {
			continue;
		}
		float u = base + along;
		for (int i = 0; i < 9; i++) {
			float n = float(i);
			float size = 0.40 - 0.05 * hash(vec2(n, 2.0));
			float gap = mod(u - whole * (n / 9.0 + 0.62 * t) + 0.5 * whole, whole) - 0.5 * whole;
			if (abs(gap) > 1.2) {
				continue;
			}
			float o = wolf(vec2(gap, d - 0.02) / size, t * 34.0 + n * 1.9);
			body = max(body, smoothstep(0.015, -0.015, o));
			rim = max(rim, smoothstep(0.045, 0.0, abs(o + 0.012)));
			wake = max(wake, step(gap, 0.0) * exp(gap * 2.6) * exp(-abs(d - 0.17) * 8.0));
		}
	}
	// Leaves blown round with them.
	float leaves = 0.0;
	for (int i = 0; i < 2; i++) {
		float n = float(i);
		vec2 q = p * (4.6 + 1.6 * n) + vec2(sin(t * 5.0 + p.y * 3.0) * 0.4 - t * 3.0, t * 2.2);
		vec2 id = floor(q);
		vec2 f = fract(q) - 0.5 - 0.25 * vec2(hash(id) - 0.5, hash(id + 4.0) - 0.5);
		float turn = 6.28 * hash(id + 7.0) + t * 8.0;
		f = vec2(cos(turn) * f.x + sin(turn) * f.y, -sin(turn) * f.x + cos(turn) * f.y);
		float leaf = smoothstep(0.03, 0.0, length(vec2(abs(f.x) + 0.10, f.y)) - 0.17);
		leaves = max(leaves, leaf * step(0.62, hash(id + 1.0 + n)));
	}
	vec3 col = mix(SHADE, PALE, clamp(rim + 0.45 * body + 0.2 * wake, 0.0, 1.0));
	col = mix(col, LEAF, leaves * (1.0 - body));
	COLOR = vec4(col, frame(max(max(0.55 * body, rim), max(0.30 * wake, 0.8 * leaves)) * 1.15, UV));
}
