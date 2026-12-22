shader_type spatial;
// Lightning for ability effects (visuals/bolt_fx.gd): jagged forked bolts that
// jump to a new shape many times a second. The mesh is strips along Y (VERTEX.y
// how far along, VERTEX.x how far a fork leans out, COLOR.r how thick, UV.x
// how far along its strip, UV.y which side, UV2 where the fork leaves the bolt
// and its number) that this turns to face the camera. The instance's Y axis is
// the bolt; INSTANCE_CUSTOM is (delay, life, seed, half width in m).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.30, 0.15, 0.95, 1.0);
uniform vec4 mid : source_color = vec4(0.62, 0.50, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
uniform float age = 0.0;
// New shapes a second.
uniform float rate = 18.0;
// How far it strays, as a share of its length, and the most that can be (m).
uniform float jag = 0.11;
uniform float jag_most = 0.5;
// The share of shapes it sits out, for static that crackles here and there.
uniform float skip = 0.0;
// Seconds it takes to reach the far end.
uniform float draw_time = 0.0;
uniform float strength = 1.0;

varying float shown;
varying float up;
varying float flick;
varying float along;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Straight runs between sharp corners: big ones, and small ones on them.
float kink(float u, float n, float key) {
	float i = floor(u * n);
	return mix(hash(vec2(i, key)), hash(vec2(i + 1.0, key)), fract(u * n)) - 0.5;
}

float stray(float u, float key) {
	return (kink(u, 5.0, key) * 1.5 + kink(u, 14.0, key + 7.3) * 0.7) * smoothstep(0.0, 0.1, u) * smoothstep(1.0, 0.9, u);
}

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float life = max(INSTANCE_CUSTOM.y, 0.05);
	up = clamp(t / life, 0.0, 1.0);
	float shape = floor(max(t, 0.0) * rate);
	float key = mod(shape * 1.37 + INSTANCE_CUSTOM.z * 91.0, 211.0);
	shown = t > 0.0 && t < life && hash(vec2(key, 3.1)) >= skip ? 1.0 : 0.0;
	flick = 0.7 + 0.6 * hash(vec2(key, 9.7));
	along = UV.x;
	vec3 axis = MODEL_MATRIX[1].xyz;
	float len = max(length(axis), 0.01);
	vec3 at = MODEL_MATRIX[3].xyz + axis * VERTEX.y;
	vec3 side = normalize(cross(axis / len, normalize(CAMERA_POSITION_WORLD - at)) + vec3(1e-5));
	float far = min(len * jag, jag_most);
	float fork = step(0.5, UV2.y);
	float off = mix(stray(VERTEX.y, key), stray(UV2.x, key) + 0.7 * kink(UV.x, 6.0, key + UV2.y * 13.0) * smoothstep(0.0, 0.2, UV.x), fork) * far;
	// Forks swap sides from shape to shape.
	off += VERTEX.x * far * 3.2 * (hash(vec2(key, UV2.y)) > 0.5 ? 1.0 : -1.0);
	at += side * off + side * (UV.y * 2.0 - 1.0) * INSTANCE_CUSTOM.w * COLOR.r * shown;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	COLOR.a = draw_time > 0.0 ? step(mix(along, UV2.x, fork), t / draw_time) * (1.0 - fork * (1.0 - step(1.0, t / draw_time))) : 1.0;
	COLOR.r = fork;
}

void fragment() {
	if (shown < 0.5 || COLOR.a < 0.5) {
		discard;
	}
	float d = abs(UV.y * 2.0 - 1.0);
	float halo = pow(max(1.0 - d, 0.00001), 2.4);
	float core = exp(-d * d * 90.0);
	float ends = mix(1.0, smoothstep(1.0, 0.3, along), COLOR.r);
	float a = (halo * 0.55 + core * 0.9) * flick * ends * (1.0 - smoothstep(0.55, 1.0, up)) * strength;
	vec3 col = mix(deep.rgb * 1.2, mid.rgb * 1.6, smoothstep(0.1, 0.6, halo));
	col = mix(col, hot.rgb * 2.4, clamp(core, 0.0, 1.0) * 0.9);
	ALBEDO = col * a;
	ALPHA = clamp(a * 0.75, 0.0, 1.0);
}
