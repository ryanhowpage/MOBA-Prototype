shader_type spatial;
// Sun Eater's head once she is a black hole: light really bends round it. Each
// point of a quad that faces the camera sends a ray past the hole; the ray
// curves, crosses the disc of falling light (sometimes twice, which is what
// draws the arch over the top) or never comes back, which is the black.
// The node's Y axis is the disc's. Lengths inside are in hole radii.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.62, 0.17, 0.01, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.92, 0.74, 1.0);
// Size of the hole itself (m); what looks black is 2.6 times that.
uniform float hole = 0.062;
// The disc's inner and outer edge.
uniform float inner = 2.9;
uniform float outer = 7.6;
uniform float power = 1.0;
const int STEPS = 44;
const float FAR = 10.0;

varying vec3 world;
varying flat vec3 middle;
varying flat mat3 turn;
varying flat float size;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap);
	float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	middle = MODEL_MATRIX[3].xyz;
	size = length(MODEL_MATRIX[1].xyz);
	turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	// In front of the neck and shoulders it stands on.
	vec3 near = normalize(CAMERA_POSITION_WORLD - middle) * 0.16 * size;
	world = middle + near + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

// The disc where a ray going `way` crosses it: light and how much it hides.
vec4 disc(vec3 at, vec3 way) {
	float r = length(at.xz);
	if (r < inner || r > outer) {
		return vec4(0.0);
	}
	float a = atan(at.z, at.x) / 6.2831853;
	// Matter winds in, faster near the hole.
	float s = a + 1.1 * log(r) - TIME * 0.16;
	float n = 0.55 * noise(vec2(s * 7.0, r * 2.4), 7.0) + 0.45 * noise(vec2(s * 19.0 + 5.0, r * 5.5), 19.0);
	float u = (r - inner) / (outer - inner);
	float body = smoothstep(0.0, 0.05, u) * pow(max(1.0 - u, 0.0001), 0.8);
	float a_ = clamp(body * (0.35 + 1.1 * smoothstep(0.25, 0.8, n)), 0.0, 1.0);
	// The side that turns toward you burns brighter.
	vec3 run = normalize(vec3(-at.z, 0.0, at.x));
	float beam = 1.0 - 0.45 * dot(run, way);
	float heat = pow(1.0 - u, 1.6) * (0.65 + 0.6 * n);
	vec3 col = mix(deep.rgb, mid.rgb * 1.15, smoothstep(0.05, 0.45, heat));
	col = mix(col, hot.rgb * 1.55, smoothstep(0.45, 1.0, heat));
	return vec4(col * beam, a_);
}

void fragment() {
	float k = hole * size;
	vec3 eye = transpose(turn) * (CAMERA_POSITION_WORLD - middle) / k;
	vec3 way = normalize(transpose(turn) * (world - CAMERA_POSITION_WORLD));
	float to = -dot(eye, way);
	float miss = length(eye + way * to);
	if (miss > FAR) {
		discard;
	}
	vec3 at = eye + way * (to - sqrt(FAR * FAR - miss * miss));
	vec3 v = way;
	float spin = dot(cross(at, v), cross(at, v));
	vec4 sum = vec4(0.0);
	float least = FAR;
	for (int i = 0; i < STEPS; i++) {
		float r = length(at);
		least = min(least, r);
		if (r < 1.0) {
			sum.a = 1.0;
			break;
		}
		if (r > FAR + 0.1 || sum.a > 0.98) {
			break;
		}
		float d = clamp(r * 0.17, 0.10, 1.2);
		v += -1.5 * spin * at / (r * r * r * r * r) * d;
		vec3 next = at + v * d;
		if (at.y * next.y < 0.0) {
			vec4 hit = disc(mix(at, next, at.y / (at.y - next.y)), way);
			sum.rgb += (1.0 - sum.a) * hit.rgb * hit.a;
			sum.a += (1.0 - sum.a) * hit.a;
		}
		at = next;
	}
	// Light that circled the hole on its way out: a thin bright edge.
	float edge = exp(-abs(miss - 2.75) * 7.0) * (1.0 - sum.a);
	float glow = exp(-max(miss - 2.6, 0.0) * 0.75) * 0.22 * smoothstep(FAR, 5.0, miss) * (1.0 - sum.a);
	sum.rgb += hot.rgb * 1.4 * edge + mid.rgb * glow;
	sum.a = clamp(sum.a + edge * 0.6 + glow * 0.2, 0.0, 1.0);
	ALBEDO = sum.rgb * power;
	ALPHA = sum.a * power;
}
