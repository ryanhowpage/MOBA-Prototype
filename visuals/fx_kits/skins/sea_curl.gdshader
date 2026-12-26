shader_type spatial;
// A wave that curls over as it runs along +Z (sea.gd). UV.x goes across it and
// UV.y up its face and over the lip.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_always, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.05, 0.35, 0.45, 1.0);
uniform vec4 mid : source_color = vec4(0.30, 0.85, 0.95, 1.0);
uniform vec4 foam : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform float age = 0.0;
uniform float life = 60.0;
// A wave that stands on its own runs on the clock and keeps its height.
uniform float clock = 0.0;
uniform float bob = 0.05;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float now = age + TIME * clock;
	float grown = 1.0 - pow(1.0 - clamp(now / 0.14, 0.0, 1.0), 2.0);
	VERTEX.y *= (0.3 + 0.7 * grown) * (1.0 + bob * sin(now * 11.0 + UV.x * 5.0));
}

void fragment() {
	float now = age + TIME * clock;
	float v = UV.y;
	float side = 1.0 - smoothstep(0.86, 1.0, abs(UV.x * 2.0 - 1.0));
	// Water climbs the face and falls off the lip.
	float streak = noise(vec2(UV.x * 16.0, v * 2.5 - now * 5.0));
	float fine = noise(vec2(UV.x * 42.0, v * 9.0 - now * 9.0));
	vec3 n = NORMAL;
	float lit = clamp(dot(n, normalize(vec3(-0.3, 0.8, 0.5))), 0.0, 1.0);
	vec3 col = mix(deep.rgb, mid.rgb, clamp(v * 0.9 + 0.4 * lit, 0.0, 1.0)) * (0.75 + 0.5 * lit);
	col += mid.rgb * 0.55 * smoothstep(0.60, 0.85, streak);
	float lip = smoothstep(0.66, 0.92, v + 0.30 * (streak - 0.5) + 0.22 * (fine - 0.5));
	float foot = 1.0 - smoothstep(0.02, 0.13, v + 0.08 * (fine - 0.5));
	float white = clamp(lip + foot * 0.9 + 0.35 * smoothstep(0.70, 0.86, fine), 0.0, 1.0);
	col = mix(col, foam.rgb, white);
	float torn = 1.0 - smoothstep(0.90, 1.0, v + 0.22 * (fine - 0.4));
	float a = side * torn * mix(0.72 + 0.15 * streak, 0.96, white);
	ALBEDO = col * a;
	ALPHA = a;
}
