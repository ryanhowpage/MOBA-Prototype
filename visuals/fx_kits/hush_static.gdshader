shader_type spatial;
// Panels of television snow for Hush's effects (visuals/fx_kits/hush.gd):
// level-meter bars, and bodies breaking up. One quad per panel in a MultiMesh,
// standing up its Y axis and turned to face the camera around it.
// INSTANCE_CUSTOM is (delay, life, seed, -) in seconds.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 mid : source_color = vec4(0.31, 0.93, 0.97, 1.0);
uniform vec4 other : source_color = vec4(0.73, 0.55, 1.0, 1.0);
uniform float age = 0.0;
// 1 shapes it like a body, 1 drops it to nothing like a level meter.
uniform float ghost = 0.0;
uniform float fall = 0.0;

varying float seed;
varying float u;
varying float wide;
varying float tall;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	u = t / max(INSTANCE_CUSTOM.y, 0.05);
	seed = INSTANCE_CUSTOM.z;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = MODEL_MATRIX[1].xyz;
	wide = max(length(MODEL_MATRIX[0].xyz), 0.01);
	float on = u > 0.0 && u < 1.0 ? 1.0 : 0.0;
	// A meter jumps to its peak, jitters there, and drops.
	float level = 1.0;
	if (ghost < 0.5) {
		level = smoothstep(0.0, 0.12, u) * (0.88 + 0.12 * sin(TIME * 37.0 + seed * 40.0));
		level *= mix(1.0, 1.0 - smoothstep(0.35, 0.62 + 0.25 * seed, u), fall);
	}
	tall = length(axis) * level;
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - base) + vec3(1e-5));
	vec3 at = base + axis * VERTEX.y * level + side * VERTEX.x * wide * 1.5 * on;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (u <= 0.0 || u >= 1.0) {
		discard;
	}
	float x = (UV.x - 0.5) * 1.5 * wide;
	float y = 1.0 - UV.y;
	float tick = floor(TIME * 22.0);
	// Rows slip sideways, more and more as the picture goes.
	float row = floor(y * tall * 16.0);
	float slip = (hash(vec2(row, tick + seed * 50.0)) - 0.5) * step(0.72 - 0.4 * u, hash(vec2(row * 1.7, tick))) * wide * (0.25 + 0.5 * u);
	x += slip;
	float half_ = wide * 0.5;
	float shape;
	if (ghost > 0.5) {
		float h = y;
		// A cloaked figure: head, shoulders, and a waist that spreads to the hem.
		float body = mix(0.30, 0.19, smoothstep(0.0, 0.45, h));
		body = mix(body, 0.29, smoothstep(0.45, 0.74, h));
		body = h > 0.74 ? 0.29 * sqrt(max(1.0 - (h - 0.74) * (h - 0.74) / 0.0081, 0.0)) : body;
		vec2 c = vec2(x / wide, (h - 0.885) * tall / wide);
		float d = min(abs(x / wide) - body, length(c) - 0.13);
		shape = smoothstep(0.05, -0.05, d) + 0.35 * smoothstep(0.16, 0.0, d);
	} else {
		shape = smoothstep(half_ * 1.1, half_ * 0.45, abs(x)) * smoothstep(1.0, 0.93, y);
	}
	vec2 cell = floor(vec2(x * 26.0 + 100.0, y * tall * 26.0));
	float n = hash(cell + tick * 0.37 + seed * 11.0);
	// A band of interference rolling up it.
	float band = smoothstep(0.75, 1.0, sin((y * tall * 2.2 - TIME * 5.0 + seed * 6.0) * 2.0));
	float lines = 0.72 + 0.28 * sin(y * tall * 90.0);
	float lit = (0.30 + 0.9 * n * n + 0.9 * band) * lines;
	vec3 col = mix(mid.rgb, other.rgb, ghost > 0.5 ? step(0.55, hash(vec2(row, tick * 0.5))) * 0.8 + 0.1 : smoothstep(0.75, 0.0, y));
	col = mix(col, vec3(1.0), 0.75 * step(0.90, n) + (ghost > 0.5 ? 0.0 : 0.6 * smoothstep(0.90, 0.99, y)));
	float gone = 1.0 - smoothstep(0.45, 1.0, u);
	// It drops out cell by cell instead of fading evenly.
	float hold = smoothstep(u * 1.15 - 0.35, u * 1.15 - 0.15, hash(cell * 1.3 + seed));
	float a = shape * gone * hold;
	ALBEDO = col * lit * a * 1.45;
	ALPHA = clamp(a * (0.30 + 0.45 * lit), 0.0, 0.9);
}
