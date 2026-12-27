shader_type canvas_item;
// Top Of The World's kill: snow peaks rise along the bottom of the screen with
// the last sun on their tops, and cloud closes round them (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 SNOW = vec3(0.96, 0.97, 1.0);
const vec3 SHADE = vec3(0.42, 0.50, 0.78);
const vec3 ROCK = vec3(0.24, 0.26, 0.42);
const vec3 SUN = vec3(1.0, 0.80, 0.54);

// A range of peaks: x how far under the ridge line, y which face (-1 the
// shaded one, 1 the lit one), z the height of this peak.
vec3 range(vec2 p, float wide, float low, float tall, float seed) {
	vec3 best = vec3(-1.0, 0.0, 0.0);
	float n0 = floor(p.x / wide);
	for (int i = -2; i <= 2; i++) {
		float n = n0 + float(i);
		float x = (n + 0.25 + 0.5 * hash(vec2(n, seed))) * wide;
		float side = pow(abs(x) / aspect, 3.0);
		float h = (0.5 + 0.5 * hash(vec2(n, seed + 1.0))) * tall * (0.6 + 1.3 * side);
		vec2 q = p - vec2(x, low - h);
		float crag = (noise(p * 24.0 + seed) - 0.5) * 0.035 + (noise(p * 60.0) - 0.5) * 0.012;
		float under = q.y - abs(q.x) * (0.95 + 0.3 * hash(vec2(n, seed + 2.0))) + crag * smoothstep(0.0, 0.05, q.y);
		if (under > best.x) {
			best = vec3(under, sign(q.x + 0.35 * q.y * (noise(vec2(q.y * 22.0, n)) - 0.4)), clamp(q.y / h, 0.0, 1.0));
		}
	}
	return best;
}

vec3 paint(vec3 m, vec2 p) {
	float lit = step(m.y, 0.0);
	vec3 col = mix(SHADE, SNOW, lit);
	col = mix(col, SUN, lit * (1.0 - smoothstep(0.1, 0.45, m.z)) * 0.75);
	float bare = smoothstep(0.35, 0.8, m.z + (noise(p * vec2(30.0, 13.0)) - 0.5) * 0.9);
	return mix(col, ROCK, bare * 0.75);
}

void fragment() {
	vec2 p = spot(UV);
	float up = 1.0 - pow(1.0 - clamp(t / 0.5, 0.0, 1.0), 3.0);
	float from = aspect - abs(p.x);
	vec3 far = range(p, 0.42, 1.0 + 0.34 * (1.0 - up), 0.36, 5.0);
	vec3 near = range(p + vec2(0.13, 0.0), 0.34, 1.05 + 0.5 * (1.0 - up), 0.19, 17.0);

	// Thin cold air down the sides, with snow blowing across.
	float air = exp(-from * 6.0) * 0.5;
	vec3 col = mix(vec3(0.62, 0.70, 0.94), SUN, smoothstep(0.2, 1.0, p.y) * 0.5);
	float alpha = air;
	float a = smoothstep(0.0, 0.005, far.x);
	col = mix(col, mix(paint(far, p), vec3(0.62, 0.68, 0.92), 0.30), a);
	alpha = max(alpha, a);

	// Cloud between the ranges and round the near one.
	float drift = noise(vec2(p.x * 2.6 - t * 1.3, p.y * 6.0)) * 0.6 + noise(vec2(p.x * 6.5 + t * 1.6, p.y * 13.0)) * 0.4;
	float band = exp(-pow((p.y - 0.90 + 0.12 * pow(abs(p.x) / aspect, 3.0)) / 0.055, 2.0));
	float cloud = smoothstep(0.30, 0.75, drift * band * 1.6) * smoothstep(0.1, 0.45, t);
	col = mix(col, SNOW, cloud * 0.9);
	alpha = max(alpha, cloud * 0.9);
	float b = smoothstep(0.0, 0.005, near.x);
	col = mix(col, paint(near, p), b);
	alpha = max(alpha, b);
	float low = smoothstep(0.35, 0.8, drift * 1.5 * smoothstep(0.90, 1.0, p.y)) * smoothstep(0.1, 0.45, t);
	col = mix(col, SNOW, low * 0.85);
	alpha = max(alpha, low * 0.85);

	vec2 g = vec2(p.x * 7.0 - t * 9.0, p.y * 16.0 - t * 5.0 + sin(p.x * 3.0));
	vec2 f = fract(g) - 0.5;
	float flake = step(0.7, hash(floor(g))) * (1.0 - smoothstep(0.06, 0.16, length(f * vec2(0.5, 1.0))));
	col = mix(col, SNOW, flake);
	alpha = max(alpha, flake * 0.85 * smoothstep(0.7, 0.1, min(from, 1.0 - abs(p.y))));
	COLOR.rgb = col;
	COLOR.a = frame(alpha, UV);
}
