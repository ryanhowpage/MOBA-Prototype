shader_type spatial;
// Lightning for ability effects (visuals/arc_fx.gd), in the shape of the
// lightning on Voyager models: it jumps to a new path many times a second, is
// pinned at both ends and throws a thin branch that comes and goes. One quad
// per bolt in a MultiMesh: its Y axis runs from one end to the other, and it
// turns around that axis to face the camera.
// INSTANCE_CUSTOM is (delay, life, seed, how often it is dark, 0 to 1).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.45, 0.15, 0.9, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.35, 0.85, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.95, 1.0, 1.0);
uniform float age = 0.0;
// New paths a second.
uniform float strikes = 15.0;
uniform float power = 1.0;

varying flat float seed;
varying flat float up;
varying flat float dark;
varying flat float shown;
varying flat float long;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	up = clamp(t / life, 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	dark = INSTANCE_CUSTOM.w;
	shown = t >= 0.0 && t < life ? 1.0 : 0.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[1].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	long = max(length(axis) / max(wide, 0.01), 1.0);
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - base) + vec3(1e-5));
	vec3 at = base + axis * VERTEX.y + side * VERTEX.x * wide * shown;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// A little toward the camera, so a bolt lying on the deck is not eaten by it.
	VERTEX *= 1.0 - 0.35 / max(length(VERTEX), 1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// Straight runs between random kinks.
float kinks(float y, float n, float s) {
	float p = y * n;
	float i = floor(p);
	return mix(hash(vec2(i, s)), hash(vec2(i + 1.0, s)), p - i) - 0.5;
}

float strand(float x, float y, float s, float pin) {
	return abs(x - (kinks(y, long * 1.7, s) * 0.95 + kinks(y, long * 5.0, s + 3.7) * 0.38) * pin);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = age * strikes + seed * 7.0;
	float s = floor(t);
	if (shown < 0.5 || hash(vec2(s, seed * 91.0)) < dark) {
		discard;
	}
	float fade = (1.0 - 0.45 * fract(t)) * (1.0 - smoothstep(0.6, 1.0, up));
	float pin = smoothstep(0.0, 0.22, y) * (1.0 - smoothstep(0.78, 1.0, y));
	float d = strand(x, y, s * 1.31 + seed, pin);
	float d2 = strand(x, y, s * 2.17 + seed + 40.0, pin * 1.35) + 0.05 + 0.6 * step(0.55, hash(vec2(s, seed)));
	float bolt = exp(-d * 24.0) + 0.5 * exp(-d2 * 34.0);
	float glow = exp(-min(d, d2 + 0.1) * 5.0) * 0.45 + exp(-abs(x) * 4.0) * 0.12;
	float ends = smoothstep(0.0, 0.02, y) * (1.0 - smoothstep(0.98, 1.0, y)) * (1.0 - smoothstep(0.7, 1.0, abs(x)));
	// Where it bites, it flares.
	float near = min(y, 1.0 - y) * long;
	float bite = exp(-length(vec2(near - 0.18, x)) * 9.0) * smoothstep(0.0, 0.12, near);
	glow *= smoothstep(0.0, 0.3, near);
	vec3 col = hot.rgb * 2.6 * smoothstep(0.35, 0.9, bolt) + mid.rgb * bolt * 1.4 + mix(deep.rgb, mid.rgb, 0.5) * glow * 1.3 + hot.rgb * bite * 1.2;
	float k = ends * fade * power;
	ALBEDO = col * k;
	ALPHA = clamp(bolt, 0.0, 1.0) * 0.55 * ends * min(k, 1.0);
}
