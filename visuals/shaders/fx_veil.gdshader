shader_type spatial;
// A round wall of moving air (visuals/veil_fx.gd): storm cloud torn into
// bands, or a thin curtain of cold light. The mesh is a cylinder one unit wide
// and tall. The side nearest the camera is lower and thinner, so whoever
// stands inside stays in view.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 low : source_color = vec4(0.45, 0.30, 0.10, 1.0);
uniform vec4 high : source_color = vec4(1.0, 0.93, 0.75, 1.0);
// Bright threads of wind drawn through it.
uniform vec4 glint : source_color = vec4(1.0, 0.98, 0.85, 1.0);
uniform float age = 0.0;
uniform float life = 4.0;
// Radians a second, and how steeply the streaks climb.
uniform float spin = 1.6;
uniform float climb = 0.8;
// Size of the clouds: around, and up the wall.
uniform vec2 grain = vec2(1.7, 2.6);
// 0 is scattered wisps, 1 a closed wall.
uniform float cover = 0.55;
uniform float thick = 0.85;
uniform float glow = 0.0;
// How much wider the top is than the foot.
uniform float flare = 0.12;
uniform float seed = 0.0;

varying vec2 way;
varying float up;
varying float shown;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(hash(i), hash(i + vec3(1, 0, 0)), hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)));
	vec4 b = vec4(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)));
	a = mix(a, b, f.z);
	return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y);
}

vec2 turned(vec2 v, float a) {
	return vec2(cos(a) * v.x - sin(a) * v.y, sin(a) * v.x + cos(a) * v.y);
}

void vertex() {
	way = normalize(VERTEX.xz);
	up = VERTEX.y;
	shown = smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(life - 0.4, life, age));
	float a = atan(way.y, way.x);
	// A lazy bulge travels round it, so it is never a perfect tube.
	float bulge = 0.035 * sin(a * 3.0 - age * spin * 1.4 + seed) + 0.02 * sin(a * 5.0 + age * spin + seed * 2.0);
	VERTEX.xz *= 1.0 + up * flare + bulge * up;
	VERTEX.y *= shown;
}

void fragment() {
	float near = smoothstep(0.1, 0.95, way.y);
	float y = up * mix(1.0, 2.1, near);
	if (y >= 1.0) {
		discard;
	}
	// Two sheets of cloud slide past each other. Slanted, so they climb.
	vec2 d1 = turned(way, -age * spin + up * climb + seed);
	vec2 d2 = turned(way, -age * spin * 1.45 + up * climb * 1.6 + seed * 3.0);
	float n1 = noise(vec3(d1 * grain.x, up * grain.y + seed * 5.0));
	float n2 = noise(vec3(d2 * grain.x * 2.3, up * grain.y * 2.4 - seed * 3.0));
	float n3 = noise(vec3(d2 * grain.x * 5.5, up * grain.y * 5.0 + seed));
	float n = 0.50 * n1 + 0.32 * n2 + 0.18 * n3;
	// The top edge frays.
	float edge = 1.0 - smoothstep(0.45, 1.0, y + (n - 0.5) * 0.7);
	float body = smoothstep(0.62 - 0.45 * cover, 0.86 - 0.36 * cover, n) * edge;
	// Threads of wind along the crests.
	float ridge = pow(clamp(1.0 - abs(2.0 * n2 - 1.0), 0.0001, 1.0), 9.0) * edge * smoothstep(0.35, 0.6, n1);
	float a = clamp(body * thick + ridge * 0.6, 0.0, 1.0) * shown * mix(1.0, 0.34, near) * smoothstep(0.0, 0.10, up + 0.02);
	float lit = clamp((n - 0.35) * 2.0 + 0.35 * up, 0.0, 1.0);
	vec3 col = mix(low.rgb, high.rgb, lit) * (1.0 + glow);
	col = mix(col, glint.rgb * 1.7, ridge * 0.7);
	ALBEDO = col * a;
	ALPHA = a * mix(0.92, 0.45, clamp(glow, 0.0, 1.0));
}
