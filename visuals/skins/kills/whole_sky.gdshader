shader_type canvas_item;
// Music Of The Spheres' kill: thin gold orbits ring the edges of the screen,
// and the small planets on them light up one after another.
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 GOLD = vec3(1.0, 0.82, 0.48);
const vec3 WHITE = vec3(1.0, 0.98, 0.92);
const vec3 WORLDS[5] = {vec3(0.86, 0.88, 0.94), vec3(0.95, 0.72, 0.36), vec3(0.62, 0.50, 0.90), vec3(0.88, 0.60, 0.38), vec3(0.98, 0.86, 0.56)};
const int COUNT = 9;

// Which orbit a point is on: 1 on the frame itself, less further in.
float orbit(vec2 p) {
	vec2 q = abs(p) / vec2(aspect, 1.0);
	q *= q;
	q *= q;
	return sqrt(sqrt(q.x + q.y + 0.000001));
}

vec2 place(float a, float r) {
	vec2 way = vec2(cos(a) * aspect, sin(a));
	return way * r / orbit(way);
}

void fragment() {
	vec2 p = spot(UV);
	float r = orbit(p);
	float line = 0.0;
	for (int i = 0; i < 3; i++) {
		float mine = 0.80 + 0.08 * float(i);
		// Each is drawn round from the top, one after the other.
		float a = mod(atan(p.x / aspect, -p.y) * (i == 1 ? -1.0 : 1.0) + 6.2831853, 6.2831853);
		float drawn = smoothstep(0.0, 0.25, smoothstep(0.02 * float(i), 0.32 + 0.04 * float(i), t) * 6.6 - a);
		float d = (r - mine) / 0.0032;
		line = max(line, drawn * (exp(-d * d) + 0.18 * exp(-abs(r - mine) * 60.0)) * (0.75 - 0.12 * float(i)));
	}
	vec3 col = mix(GOLD * 0.75, GOLD, smoothstep(0.2, 0.7, line));
	float glow = line;
	for (int k = 0; k < COUNT; k++) {
		float f = float(k);
		float a = -1.5707963 + 6.2831853 * f / float(COUNT) + 0.10 * t * (k % 2 == 0 ? 1.0 : -1.0);
		float mine = 0.80 + 0.08 * float((k * 2) % 3);
		vec2 d = p - place(a, mine);
		float size = 0.034 + 0.014 * float((k * 3) % 4);
		float far = length(d);
		float start = 0.06 + 0.055 * f;
		float here = smoothstep(start - 0.05, start, t);
		float awake = smoothstep(start, start + 0.05, t);
		float pop = 1.0 + 0.35 * awake * (1.0 - smoothstep(start + 0.05, start + 0.22, t));
		size *= pop * mix(0.7, 1.0, awake);
		float disc = here * smoothstep(size, size - 0.006, far);
		// A lighter band across it, and a lit side.
		float band = smoothstep(0.006, 0.0, abs(d.y + d.x * 0.35 + 0.004) - size * 0.22);
		vec3 body = WORLDS[k % 5] * mix(0.45, 1.0, awake);
		body = mix(body, WHITE, 0.45 * band * awake);
		body *= 0.72 + 0.28 * smoothstep(-size, size, -d.x - d.y);
		float halo = awake * exp(-max(far - size, 0.0) * 22.0) * 0.55;
		// The note it gives: one ring that runs out from it.
		float since = clamp((t - start) / 0.3, 0.0, 1.0);
		float ring = awake * (1.0 - since) * exp(-pow(abs(far - size - 0.16 * since) / 0.007 + 0.0001, 2.0)) * 0.8;
		col = mix(col, WORLDS[k % 5], clamp(halo + ring, 0.0, 1.0) * (1.0 - disc));
		col = mix(col, body, disc);
		glow = max(glow, max(disc, max(halo, ring)));
	}
	COLOR = vec4(col, frame(glow * 1.25 + 0.05, UV));
}
