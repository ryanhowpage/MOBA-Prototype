shader_type canvas_item;
// First Contact's kill: round letters are written along the edges one after the
// other, like a reply being typed (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 ROSE = vec3(1.0, 0.42, 0.82);
const vec3 AMBER = vec3(1.0, 0.77, 0.42);
const vec3 NIGHT = vec3(0.10, 0.04, 0.16);
const float STEP = 0.235;

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// One letter in a unit cell, `k` which one, `u` how much of it is written.
float letter(vec2 q, float k, float u) {
	float turn = k * 2.4;
	float a = fract((atan(q.y, q.x) - turn) / TAU + 1.0);
	float ring = 1.0 - smoothstep(0.05, 0.085, abs(length(q) - 0.36 - 0.02 * sin(a * TAU * 2.0 + k)));
	ring *= step(a, 0.86) * step(a, u * 1.4);
	vec2 m = vec2(q.x * cos(turn) + q.y * sin(turn), q.y * cos(turn) - q.x * sin(turn));
	float kind = mod(k, 4.0);
	float d = kind < 1.0 ? abs(length(m) - 0.14) : kind < 2.0 ? seg(m, vec2(-0.52, 0.0), vec2(0.2, 0.0))
			: kind < 3.0 ? min(seg(m, vec2(-0.18, 0.12), vec2(0.18, 0.12)), seg(m, vec2(0.18, 0.12), vec2(-0.1, -0.16))) : min(length(m) - 0.03, seg(m, vec2(0.12, -0.1), vec2(0.5, -0.24)));
	return max(ring, (1.0 - smoothstep(0.045, 0.08, d)) * smoothstep(0.6, 0.9, u));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 far = vec2(aspect, 1.0) - 0.125;
	// Which edge this is by, and how far along the whole frame, from the top left.
	vec2 from = far - abs(p);
	float along;
	vec2 q;
	float whole = 4.0 * (far.x + far.y);
	if (from.y < from.x) {
		along = p.y < 0.0 ? p.x + far.x : 3.0 * far.x + 2.0 * far.y - p.x;
		q = vec2(0.0, from.y);
	} else {
		along = p.x > 0.0 ? 2.0 * far.x + p.y + far.y : 4.0 * far.x + 3.0 * far.y - p.y;
		q = vec2(0.0, from.x);
	}
	float count = floor(whole / STEP);
	float s = along / whole * count;
	float id = floor(s);
	q.x = (fract(s) - 0.5);
	q.y /= STEP;
	// Two hands write at once, from both top corners down to the bottom.
	float half_ = fract(id / count * 2.0);
	float when = half_ * 0.42;
	float u = clamp((t - when) / 0.06, 0.0, 1.0);
	float ink = letter(q, id, u) * step(0.001, u);
	float fresh = exp(-max(t - when, 0.0) * 9.0) * step(when, t);
	vec3 hand = mod(id, 2.0) < 1.0 ? ROSE : AMBER;
	float glow = exp(-dot(q, q) * 3.0) * step(0.001, u) * 0.45;
	COLOR.rgb = mix(mix(NIGHT, hand, glow * 1.2), mix(hand, vec3(1.0), 0.35 + 0.45 * fresh), ink);
	COLOR.a = frame(max(max(ink, glow), 0.45 * smoothstep(0.86, 1.0, max(abs(p.x) / aspect, abs(p.y)))), UV);
}
