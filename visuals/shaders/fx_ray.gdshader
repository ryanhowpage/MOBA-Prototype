shader_type spatial;
// Thick, soft beams of light (visuals/ray_fx.gd): an orbital strike standing
// on the deck, or the wake lying behind a shot. One quad per ray in a
// MultiMesh: its Y axis is the way the ray runs, and it turns around that axis
// to face the camera. INSTANCE_CUSTOM is (delay, life, seed, -) in seconds.
// A white-hot core, a boiling sheath that cools outward, and a wide faint halo.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.70, 0.10, 0.40, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.35, 0.70, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.95, 1.0, 1.0);
// Seconds since it was lit.
uniform float age = 0.0;
// How fast the light runs along it: down the ray when positive.
uniform float flow = 6.0;
// Soft start and end, as shares of the length.
uniform float foot = 0.04;
uniform float tip = 0.35;
// How much it narrows toward the tip: 1 ends in a point.
uniform float taper = 0.0;
// How wide it starts, as a share of its width, and the share of its length by
// which it is all there: a beam out of a barrel starts as thin as the barrel.
uniform float throat = 1.0;
uniform float open_by = 0.2;
// How ragged the sheath is.
uniform float boil = 1.0;
uniform float power = 1.0;

varying float seed;
varying float wide;
varying float tall;
varying float gone;
varying float girth;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	float life = max(INSTANCE_CUSTOM.y, 0.01);
	float t = (age - INSTANCE_CUSTOM.x) / life;
	seed = INSTANCE_CUSTOM.z;
	// Snaps open a little too wide, settles, then closes to a thread and dies.
	float open = smoothstep(0.0, 1.0, clamp((age - INSTANCE_CUSTOM.x) / min(0.09, life * 0.25), 0.0, 1.0));
	gone = smoothstep(0.45, 1.0, t);
	girth = t < 0.0 || t > 1.0 ? 0.0 : open * (1.0 + 0.35 * (1.0 - smoothstep(0.0, 0.3, t))) * (1.0 - 0.75 * gone);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[1].xyz;
	wide = length(MODEL_MATRIX[0].xyz);
	tall = length(axis);
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - base));
	vec3 at = base + axis * VERTEX.y + side * VERTEX.x * wide * girth;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = abs(UV.x * 2.0 - 1.0) / max((1.0 - taper * y) * mix(throat, 1.0, smoothstep(0.0, max(open_by, 0.001), y)), 0.02);
	// Meters along it, so a long ray is not a stretched short one.
	float m = y * tall / max(wide, 0.05);
	float side = UV.x < 0.5 ? 0.0 : 9.0;
	float t = TIME * flow;
	float n = 0.6 * noise(vec2(m * 1.6 + t + seed * 7.0, x * 1.5 + side + seed))
			+ 0.4 * noise(vec2(m * 4.0 + t * 1.7 - seed * 3.0, x * 3.0 + side));
	float ragged = (n - 0.5) * boil;
	float core = 1.0 - smoothstep(0.05, 0.20 + 0.10 * ragged, x);
	float sheath = 1.0 - smoothstep(0.12, 0.62 + 0.45 * ragged, x);
	float halo = pow(max(1.0 - x, 0.0), 2.0);
	float ends = smoothstep(0.0, max(foot, 0.001), y) * smoothstep(1.0, 1.0 - max(tip, 0.001), y);
	float k = ends * power * (1.0 - gone * gone);
	vec3 col = deep.rgb * halo * 0.45 + mid.rgb * 1.35 * sheath * (0.55 + 0.6 * n) + hot.rgb * 2.2 * core;
	float cover = clamp(core * 0.8 + sheath * 0.45 + halo * 0.10, 0.0, 0.9);
	if (k * (cover + halo) < 0.004 || x > 1.0) {
		discard;
	}
	ALBEDO = col * k;
	ALPHA = cover * min(k, 1.0);
}
