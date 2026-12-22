shader_type spatial;
// Columns of steam and meltwater that burst up out of the deck, fan out and
// tear loose (visuals/jet_fx.gd). One quad per column in a MultiMesh: its Y
// axis is the way the column shoots, and it turns around that axis to face the
// camera. INSTANCE_CUSTOM is (delay, life, seed, -).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.10, 0.45, 0.52, 1.0);
uniform vec4 mid : source_color = vec4(0.60, 0.92, 0.97, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
// How far a column tips toward the camera's up, so it still reads as tall from above.
uniform float lean = 0.28;
uniform float speed = 1.0;

varying float seed;
varying float shoot;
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
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	seed = INSTANCE_CUSTOM.z;
	shoot = 1.0 - pow(clamp(1.0 - t / min(0.24, life * 0.35), 0.0001, 1.0), 2.5);
	gone = smoothstep(0.32, 1.0, t / life);
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	float wide = length(MODEL_MATRIX[0].xyz) * (1.0 + 0.35 * gone);
	tall = length(MODEL_MATRIX[1].xyz) * (1.0 + 0.18 * gone);
	vec3 up = normalize(mix(axis, INV_VIEW_MATRIX[1].xyz, lean));
	vec3 side = normalize(cross(up, CAMERA_POSITION_WORLD - base));
	vec3 at = base + (side * VERTEX.x * wide + up * VERTEX.y * tall) * step(0.0, t) * step(t, life);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * speed;
	// Sways a little, more toward the top.
	x += (noise(vec2(seed * 9.0, y * 1.6 - t * 1.8)) - 0.5) * 0.5 * y;
	// Water drawn out into streaks low down, curling into cloud at the head.
	float rush = 0.6 * noise(vec2(x * 6.5 + seed * 13.0, y * 2.0 - t * 5.5))
			+ 0.4 * noise(vec2(x * 13.0 - seed * 7.0, y * 3.6 - t * 8.0));
	float curl = 0.6 * noise(vec2(x * 2.6 + seed * 5.0, y * 3.4 - t * 2.6))
			+ 0.4 * noise(vec2(x * 5.8 - seed * 3.0, y * 7.0 - t * 4.2));
	float n = mix(rush, curl, smoothstep(0.25, 0.8, y));
	float wide = mix(0.30, 0.92, pow(max(y, 0.0001), 1.2));
	float body = 1.0 - abs(x) / wide - (n - 0.22) * (0.95 + 0.75 * y);
	// The head climbs, then the foot dries up and the rest drifts off.
	body -= 1.6 * smoothstep(shoot * 0.95 - 0.50, shoot * 0.95, y + 0.45 * (n - 0.5));
	body -= 1.4 * gone * (0.35 + 0.65 * (1.0 - smoothstep(gone * 1.2 - 0.45, gone * 1.2, y))) + 0.5 * gone * n;
	body -= smoothstep(0.82, 1.0, abs(UV.x * 2.0 - 1.0));
	if (body <= 0.0) {
		discard;
	}
	float warm = body * (1.15 - 0.55 * y) * (1.0 - 0.4 * gone);
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.02, 0.50, warm));
	col = mix(col, hot.rgb * 1.8, smoothstep(0.42, 1.0, warm + 0.25 * (n - 0.5)));
	float thick = smoothstep(0.0, 0.60, body) * smoothstep(0.0, 0.06, y) * (1.0 - 0.6 * gone);
	ALBEDO = col * thick;
	ALPHA = thick * mix(0.45, 0.85, smoothstep(0.1, 0.6, warm));
}
