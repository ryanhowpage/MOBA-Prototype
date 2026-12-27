shader_type canvas_item;
// Never Forgets' kill: golden cracks run in along the edges like a mended bowl,
// and small painted elephants walk the bottom of the screen (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 STONE = vec3(0.36, 0.33, 0.29);
const vec3 IVORY = vec3(0.95, 0.90, 0.78);
const vec3 GOLD = vec3(0.96, 0.72, 0.26);
const vec3 SHINE = vec3(1.0, 0.95, 0.76);
const vec3 PAINT = vec3(0.42, 0.19, 0.33);

// How far `p` is from the nearest seam between shards; y: the shard's own number.
vec2 seam(vec2 p) {
	vec2 i = floor(p);
	vec2 near = vec2(0.0);
	float best = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + 0.5 + 0.42 * (vec2(hash(c), hash(c + 17.0)) * 2.0 - 1.0);
			float d = distance(p, at);
			if (d < best) {
				best = d;
				near = at;
				id = hash(c + 5.0);
			}
		}
	}
	float gap = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + 0.5 + 0.42 * (vec2(hash(c), hash(c + 17.0)) * 2.0 - 1.0);
			vec2 way = at - near;
			if (dot(way, way) > 0.0001) {
				gap = min(gap, dot(p - (at + near) * 0.5, -normalize(way)));
			}
		}
	}
	return vec2(gap, id);
}

float ball(vec2 p, vec2 at, vec2 r) {
	return length((p - at) / r) - 1.0;
}

float limb(vec2 p, vec2 a, vec2 b, float r) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) / r - 1.0;
}

// An elephant one unit tall with its feet on 0, walking right; y runs down.
// x: 1 in the body, y: 1 in its cloth.
vec2 elephant(vec2 p, float step_at) {
	float d = ball(p, vec2(0.0, -0.62), vec2(0.46, 0.30));
	d = min(d, ball(p, vec2(0.46, -0.74), vec2(0.21, 0.22)));
	d = min(d, limb(p, vec2(0.60, -0.66), vec2(0.70, -0.30), 0.065));
	d = min(d, limb(p, vec2(0.70, -0.30), vec2(0.80 + 0.03 * sin(step_at), -0.20), 0.048));
	d = min(d, limb(p, vec2(-0.45, -0.66), vec2(-0.55, -0.36), 0.026));
	for (int i = 0; i < 4; i++) {
		float x = -0.32 + 0.20 * float(i) + (i > 1 ? 0.06 : 0.0);
		float s = sin(step_at + 1.6 * float(i));
		d = min(d, limb(p, vec2(x, -0.45), vec2(x + 0.07 * s, -0.08 - 0.05 * max(cos(step_at + 1.6 * float(i)), 0.0)), 0.085));
	}
	float ear = ball(p, vec2(0.33, -0.70), vec2(0.13, 0.19));
	float in_body = 1.0 - smoothstep(0.0, 0.10, d);
	float cloth = step(abs(p.x + 0.04), 0.21) * step(p.y, -0.50) * in_body * step(0.12, abs(ear));
	return vec2(in_body * step(0.09, abs(ear)), cloth);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 off = vec2(aspect - abs(p.x), 1.0 - abs(p.y));
	float from = min(off.x, off.y);

	// Pale shards of old stone, with gold run into the seams from the outside in.
	vec2 s = seam(p * 4.6 + 3.0);
	float run = smoothstep(0.0, 0.42, t) * 0.52;
	float ragged = from + 0.10 * (noise(p * 5.0) - 0.5);
	float there = 1.0 - smoothstep(run - 0.10, run, ragged);
	float line = (1.0 - smoothstep(0.022, 0.050, s.x)) * there;
	float halo = exp(-max(s.x, 0.0) * 13.0) * there * 0.4;
	vec3 col = mix(STONE, IVORY, 0.25 + 0.5 * s.y) * (0.88 + 0.2 * noise(p * 40.0));
	float alpha = there * (1.0 - smoothstep(0.05, 0.30, ragged)) * 0.72;
	float front = exp(-abs(ragged - run + 0.05) * 22.0);
	col = mix(col, GOLD, max(line, halo));
	col = mix(col, SHINE, line * clamp(0.35 + front, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.03, s.x)));
	alpha = max(alpha, max(line, halo));

	// The herd along the bottom.
	float ground = 0.965;
	alpha = max(alpha, smoothstep(ground - 0.004, ground, p.y) * 0.8);
	col = mix(col, GOLD, (1.0 - smoothstep(0.003, 0.006, abs(p.y - ground))));
	float wide = 0.235;
	float x = p.x - t * 0.30;
	float n = floor(x / wide);
	float tall = 0.095 + 0.045 * hash(vec2(n, 2.0));
	vec2 q = vec2((fract(x / wide) - 0.46) * wide, p.y - ground) / tall;
	if (q.y > -1.15 && q.y < 0.05) {
		vec2 e = elephant(q, t * 17.0 + n * 2.1);
		col = mix(col, PAINT, e.x);
		col = mix(col, GOLD, e.y);
		alpha = max(alpha, e.x);
	}
	COLOR.rgb = col;
	COLOR.a = frame(alpha, UV);
}
