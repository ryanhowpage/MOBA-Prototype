shader_type spatial;
// Tongues of fire standing up off the deck (visuals/flame_fx.gd). One quad per
// tongue in a MultiMesh: its Y axis is the way the flame licks, and it turns
// around that axis to face the camera. INSTANCE_CUSTOM is (delay, life, seed,
// lift). It burns like the game's other particles: a white-hot heart that
// blooms, a soft falloff and thin licks that add light to what is behind them.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.80, 0.27, 0.03, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.55, 1.0);
// Seconds since the fire was lit.
uniform float age = 0.0;
// Height and strength of the whole fire, for one that builds up or dies down.
uniform float power = 1.0;
// How far a tongue tips toward the camera's up, so a camera looking down on
// it still sees a tall flame.
uniform float lean = 0.3;
uniform float speed = 1.0;

varying float seed;
varying float gone;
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
	float t = clamp((age - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.01), 0.0, 1.0);
	seed = INSTANCE_CUSTOM.z;
	// Shoots up, holds, then tears off the ground and burns out as it climbs.
	float shoot = clamp((age - INSTANCE_CUSTOM.x) / clamp(INSTANCE_CUSTOM.y * 0.28, 0.01, 0.25), 0.0, 1.0);
	float rise = 1.0 - pow(1.0 - shoot, 3.0);
	gone = smoothstep(0.42, 1.0, t);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	float wide = length(MODEL_MATRIX[0].xyz);
	tall = length(MODEL_MATRIX[1].xyz) * rise * power;
	vec3 up = normalize(mix(axis, INV_VIEW_MATRIX[1].xyz, lean));
	vec3 side = normalize(cross(up, CAMERA_POSITION_WORLD - base));
	vec3 at = base + side * VERTEX.x * wide * (0.6 + 0.4 * rise) * sqrt(min(power, 1.0))
			+ up * (VERTEX.y * tall + gone * INSTANCE_CUSTOM.w);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * speed;
	// A rounded root, higher at its sides than in the middle.
	y -= 0.13 * x * x + 0.05 * noise(vec2(x * 5.0 + seed * 11.0, t * 2.0));
	if (y < 0.0) {
		discard;
	}
	// The tip whips more than the root.
	x += (noise(vec2(seed * 7.0, y * 1.9 - t * 2.4)) - 0.5) * 1.3 * y;
	// Coarse curls, then finer and faster ones that shred the edge.
	float n = 0.52 * noise(vec2(x * 2.2 + seed * 13.0, y * 2.4 - t * 3.0))
			+ 0.30 * noise(vec2(x * 4.8 - seed * 5.0, y * 4.6 - t * 5.2))
			+ 0.18 * noise(vec2(x * 10.0 + seed * 3.0, y * 8.5 - t * 8.0));
	// A tall lick between two short ones, all from one broad root.
	float body = -1.0;
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float beat = noise(vec2(seed * 3.0 + f * 5.0, t * 1.7));
		float top = (k == 0 ? 0.86 : 0.42) + 0.24 * beat;
		float at = k == 0 ? 0.0 : (f * 2.0 - 3.0) * (0.38 + 0.1 * y);
		float wide = k == 0 ? 0.66 : 0.40;
		body = max(body, wide * pow(max(1.0 - y / top, 0.0), 0.8) - abs(x - at));
	}
	float heat = body - (n - 0.40) * (0.30 + 0.75 * y) - gone * (0.10 + 0.6 * n) - (0.06 + 0.4 * gone) * smoothstep(0.30, 0.0, y);
	// Nothing is left hanging in the air once it has burned out.
	heat -= 0.7 * pow(gone, 5.0);
	// Nothing reaches the sides of its quad.
	heat -= 0.5 * smoothstep(0.8, 1.0, abs(UV.x * 2.0 - 1.0));
	if (heat <= 0.0) {
		discard;
	}
	// Cools from the heart outward, and toward the tips.
	float warm = heat * (1.12 - 0.45 * y) * (1.0 - 0.35 * gone);
	vec3 col = mix(deep.rgb * 0.9, mid.rgb * 1.35, smoothstep(0.02, 0.24, warm));
	col = mix(col, hot.rgb * 2.2, smoothstep(0.20, 0.52, warm));
	// The root melts into the deck's glow instead of ending in a cut line.
	float thick = smoothstep(0.0, 0.20, heat) * smoothstep(0.0, 0.16, y) * (1.0 - 0.5 * gone * gone);
	ALBEDO = col * thick;
	// Covering enough to hold its color on a bright map, light enough to glow.
	ALPHA = thick * mix(0.45, 0.85, smoothstep(0.05, 0.35, warm));
}
