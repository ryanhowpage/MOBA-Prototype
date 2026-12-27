shader_type spatial;
// Tears in space for ability effects (visuals/rift_fx.gd): a slit of night
// that splits open, shows the stars behind it and snaps shut, or a black sun.
// One quad per tear in a MultiMesh: its Y axis is the way the tear runs, and it
// turns around that axis to face the camera (a black sun always faces it).
// INSTANCE_CUSTOM is (delay, life, seed, -) in seconds.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

// What is behind it, the glow around it, and its burning lip.
uniform vec4 dark : source_color = vec4(0.03, 0.01, 0.07, 1.0);
uniform vec4 mid : source_color = vec4(0.55, 0.25, 0.9, 1.0);
uniform vec4 hot : source_color = vec4(0.95, 0.88, 1.0, 1.0);
uniform float age = 0.0;
// 1 is a black sun, 0 a slit.
uniform float disc = 0.0;
// How ragged the lip is, how far the glow licks out, how many stars show.
uniform float rag = 0.5;
uniform float halo = 1.0;
uniform float stars = 1.0;
// 1 makes a tear a tongue of night: broad at its foot, swaying to a point.
uniform float tongue = 0.0;
uniform float power = 1.0;

// The quad is this much bigger than the tear, for its glow.
const float WIDE = 2.6;
const float LONG = 1.24;

varying float seed;
varying float open;
varying float wide;
varying float tall;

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
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	float t = age - INSTANCE_CUSTOM.x;
	seed = INSTANCE_CUSTOM.z;
	// Rips open a little too wide, holds, then closes to a line.
	float c = clamp(t / min(0.16, life * 0.3), 0.0, 1.0) - 1.0;
	open = t > 0.0 && t < life ? (1.0 + 2.7 * c * c * c + 1.7 * c * c) * (1.0 - smoothstep(0.62, 1.0, t / life)) : 0.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[1].xyz;
	wide = max(length(MODEL_MATRIX[0].xyz), 0.01);
	tall = max(length(axis), 0.01);
	vec3 at;
	if (disc > 0.5) {
		at = base + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * wide * WIDE;
	} else {
		vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - base) + vec3(1e-5));
		at = base + axis * (VERTEX.y * LONG + 0.5) + side * VERTEX.x * wide * WIDE;
	}
	at = open > 0.001 ? at : base;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (open <= 0.001) {
		discard;
	}
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	// Meters from the lip: below zero is inside the tear.
	float d;
	vec2 at;
	float ends = 1.0;
	float t = TIME;
	if (disc > 0.5) {
		at = p * WIDE * 0.5 * wide;
		float a = atan(p.y, p.x);
		float n = noise(vec2(a * 2.2 + 7.0, t * 1.4 + seed * 9.0)) + noise(vec2(a * 5.0 + 20.0, t * 2.1));
		d = length(at) - wide * 0.5 * open * (1.0 + rag * 0.12 * (n - 1.0));
	} else {
		float y = p.y * 0.5 * LONG + 0.5;
		at = vec2(p.x * WIDE * 0.5 * wide, y * tall);
		float n = noise(vec2(at.y * 3.0 - t * 1.2, seed * 31.0 + step(0.0, p.x) * 5.0)) - 0.5
				+ 0.6 * (noise(vec2(at.y * 9.0 + t * 1.7, seed * 11.0 + step(0.0, p.x) * 3.0)) - 0.5);
		float inside = clamp(y, 0.0, 1.0);
		// Widest below the middle, drawn out thin toward the tip.
		// Never pow() of zero: some graphics drivers answer with not a number.
		float lens = pow(max(sin(3.14159 * pow(max(inside, 0.0001), 0.8)), 0.0001), 1.25);
		if (tongue > 0.5) {
			at.x -= (sin(inside * 4.2 - t * 3.2 + seed * 19.0) + 0.5 * sin(inside * 8.0 - t * 5.0 + seed * 7.0)) * wide * 0.22 * inside;
			lens = pow(max(1.0 - inside, 0.0001), 0.75) * smoothstep(-0.02, 0.16, inside);
		}
		float half_ = wide * 0.5 * open * lens * (1.0 + 1.5 * rag * n);
		d = abs(at.x) - half_ + max(max(-y, y - 1.0), 0.0) * tall;
		ends = smoothstep(-0.12, 0.08, y) * smoothstep(1.12, 0.86, y);
	}
	// The lip burns unevenly, brighter where the night licks out of it.
	float lick = noise(at * 4.0 + vec2(seed * 13.0, -t * 2.0)) * 0.65 + noise(at * 11.0 + vec2(-t, -t * 3.0)) * 0.35;
	float lip = clamp(wide * 0.05, 0.014, 0.045) * (0.6 + 0.9 * lick);
	float in_ = smoothstep(lip, -lip * 1.6, d);
	float rim = exp(-d * d / (lip * lip)) * (0.10 + 1.25 * lick * lick);
	float reach = clamp(wide * 0.62 * halo, 0.05, max(wide * 0.78, 0.05));
	float glow = pow(clamp(1.0 - max(d, 0.0) / reach, 0.0001, 1.0), 2.6) * (0.15 + 1.15 * lick) * (1.0 - in_);
	// Light bleeds in over the lip, so the dark has depth.
	float bleed = exp(min(d, 0.0) / max(wide * 0.10, 0.02)) * in_;
	// Fades out before the quad ends.
	vec2 q = abs(vec2(UV.x - 0.5, UV.y - 0.5)) * 2.0;
	float edge = smoothstep(1.0, 0.72, q.x) * (disc > 0.5 ? smoothstep(1.0, 0.72, q.y) : 1.0);
	// Clouds and stars, sliding a little behind the opening.
	vec2 far = at * 1.5 + vec2(seed * 40.0, t * 0.12);
	float cloud = noise(far * 1.6) * noise(far * 3.7 + 5.0);
	vec2 cell = floor(at * 5.5 + seed * 17.0 + vec2(0.0, t * 0.25));
	vec2 f = fract(at * 5.5 + seed * 17.0 + vec2(0.0, t * 0.25)) - 0.5;
	float star = smoothstep(0.16, 0.0, length(f - (vec2(hash(cell), hash(cell + 4.0)) - 0.5) * 0.5))
			* step(0.66, hash(cell + 9.0)) * (0.6 + 0.4 * sin(t * 5.0 + hash(cell) * 30.0)) * stars;
	vec3 deep_sky = dark.rgb + mid.rgb * (cloud * 0.55 + bleed * 0.55 * lick) + hot.rgb * star * 1.8;
	float k = ends * edge * power;
	ALBEDO = (deep_sky * in_ + hot.rgb * 1.9 * rim + mid.rgb * 1.15 * glow) * k;
	ALPHA = clamp(max(in_ * 0.97, max(rim * 0.8, glow * 0.4)) * ends * edge * min(power, 1.0), 0.0, 1.0);
}
