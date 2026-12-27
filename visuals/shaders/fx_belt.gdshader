shader_type spatial;
// Solid pieces that circle a spot (visuals/belt_fx.gd): wreckage, moon rock,
// scrap in a magnet's grip. Lit and opaque like the models, in one draw.
// INSTANCE_CUSTOM is (angle, how far out in m, height in m, seed). The
// instance is only scaled, so its axes are the effect's own.
render_mode cull_disabled;

uniform vec4 low : source_color = vec4(0.35, 0.38, 0.45, 1.0);
uniform vec4 high : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
// Radians a second; pieces nearer the middle go faster.
uniform float speed = 2.0;
// How far out they start and end, as shares of their own distance, and the
// seconds each change takes.
uniform float from = 1.6;
uniform float to = 1.0;
uniform float open = 0.25;
uniform float shut = 0.25;
// Tips the whole orbit toward the camera (radians).
uniform float tilt = 0.0;
uniform float bob = 0.08;
uniform float spin = 2.5;
// Light of their own, along edges that turn away.
uniform float glow = 0.5;
uniform float rough = 0.55;
uniform float metal = 0.25;
uniform float reach = 1.0;

varying float tone;

mat3 turn(vec3 a, float r) {
	float c = cos(r);
	float s = sin(r);
	float k = 1.0 - c;
	return mat3(vec3(k * a.x * a.x + c, k * a.x * a.y + s * a.z, k * a.x * a.z - s * a.y),
			vec3(k * a.x * a.y - s * a.z, k * a.y * a.y + c, k * a.y * a.z + s * a.x),
			vec3(k * a.x * a.z + s * a.y, k * a.y * a.z - s * a.x, k * a.z * a.z + c));
}

void vertex() {
	float seed = INSTANCE_CUSTOM.w;
	float come = clamp((age - 0.12 * seed * open) / open, 0.0, 1.0);
	float ease = 1.0 - (1.0 - come) * (1.0 - come) * (1.0 - come);
	float leave = smoothstep(life - shut, life, age + 0.1 * seed * shut);
	float far = INSTANCE_CUSTOM.y * mix(from, 1.0, ease) * mix(1.0, to, leave);
	float rate = speed * mix(1.0, sqrt(reach / max(INSTANCE_CUSTOM.y, 0.1)), 0.7) * (0.92 + 0.16 * seed);
	float a = INSTANCE_CUSTOM.x + rate * age;
	vec3 axis = normalize(vec3(sin(seed * 31.0), 0.6 + cos(seed * 17.0), cos(seed * 23.0)) + 0.001);
	mat3 r = turn(axis, spin * (0.5 + seed) * age + seed * 6.3);
	float size = min(come * 2.5, 1.0) * (1.0 - leave);
	vec3 scl = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX = r * VERTEX * size;
	NORMAL = r * NORMAL;
	vec3 at = vec3(sin(a) * far, 0.0, cos(a) * far);
	// Lower on the camera's side, so nobody inside is hidden.
	float high_ = INSTANCE_CUSTOM.z * (1.0 - 0.35 * max(cos(a), 0.0)) + bob * sin(age * 2.3 + seed * 6.3);
	at.y = high_ * mix(0.4, 1.0, ease) - at.z * sin(tilt);
	at.z *= cos(tilt);
	VERTEX += at / max(scl, vec3(0.001));
	tone = fract(seed * 7.7);
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 0.9999), 2.5);
	ALBEDO = low.rgb * (0.75 + 0.5 * tone);
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = high.rgb * glow * (0.12 + edge);
}
