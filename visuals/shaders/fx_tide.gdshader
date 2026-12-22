shader_type spatial;
// A wall of water that rolls out or in as a ring (visuals/tide_fx.gd): a clear
// body streaked with light, a crest that curls the way it runs, and foam
// tearing off the top. The mesh is a strip around the ring: UV.x is how far
// around, UV.y how far up the wall.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.10, 0.32, 0.34, 1.0);
uniform vec4 mid : source_color = vec4(0.45, 0.80, 0.76, 1.0);
uniform vec4 foam : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform float age = 0.0;
uniform float life = 0.8;
// Where it starts and ends (m), and how high it stands at its best (m).
uniform float r_from = 1.0;
uniform float r_to = 3.0;
uniform float tall = 1.2;
// How far the crest hangs over, and turns a second.
uniform float curl = 0.7;
uniform float swirl = 0.6;
uniform float thick = 0.8;

varying float height;
varying float lit;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Noise that closes on itself every `wrap` steps around the ring.
float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, wrap);
	float b = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x),
			mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float t = clamp(age / life, 0.0, 1.0);
	float run = 1.0 - (1.0 - t) * (1.0 - t);
	float r = mix(r_from, r_to, run);
	float way = sign(r_to - r_from + 1e-4);
	float a = UV.x * 6.2831853 + swirl * age;
	float swell = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.55, 1.0, t));
	float h = tall * swell * (0.7 + 0.6 * noise(vec2(UV.x * 9.0, age * 1.6), 9.0));
	// Lower on the camera's side.
	h *= 1.0 - 0.45 * max(cos(a), 0.0);
	float v = UV.y;
	float out_ = way * h * (curl * v * v * v - 0.35 * (1.0 - v) * (1.0 - v));
	float y = h * sin(v * 1.75) * (1.0 - 0.10 * v * v);
	height = h;
	VERTEX = vec3(sin(a) * (r + out_), y + 0.03, cos(a) * (r + out_));
	NORMAL = normalize(vec3(sin(a) * -way, 0.6 + v, cos(a) * -way));
	lit = clamp(dot(NORMAL, normalize(vec3(-0.35, 0.8, 0.45))), 0.0, 1.0);
}

void fragment() {
	float v = UV.y;
	float t = clamp(age / life, 0.0, 1.0);
	float streak = noise(vec2(UV.x * 40.0, v * 2.2 - age * 3.2), 40.0);
	float fine = noise(vec2(UV.x * 90.0, v * 6.0 - age * 5.0), 90.0);
	float crest = smoothstep(0.62, 0.95, v + 0.38 * (streak - 0.5) + 0.2 * (fine - 0.5));
	// Holes tear in the last of the lip, so it never ends in a hard edge.
	float torn = 1.0 - smoothstep(0.80, 1.0, v + 0.35 * (fine - 0.35));
	float foot = smoothstep(0.0, 0.16, v);
	float glint = smoothstep(0.62, 0.86, streak) * (1.0 - crest);
	vec3 col = mix(deep.rgb, mid.rgb, clamp(v * 0.8 + 0.35 * lit, 0.0, 1.0)) * (0.65 + 0.6 * lit);
	col += mid.rgb * glint * 0.9;
	// Flecks of foam ride up the face.
	col = mix(col, foam.rgb, 0.6 * smoothstep(0.66, 0.84, fine) * smoothstep(0.1, 0.5, v));
	col = mix(col, foam.rgb * (0.85 + 0.45 * lit), crest);
	float gone = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.6, 1.0, t));
	float a = foot * torn * gone * thick * mix(0.55 + 0.25 * streak, 0.95, crest) * smoothstep(0.02, 0.12, height);
	ALBEDO = col * a;
	ALPHA = a;
}
