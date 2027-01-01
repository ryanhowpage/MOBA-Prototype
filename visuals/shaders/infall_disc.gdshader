shader_type spatial;
// The disc of hot gas round Infall's waist (entities/models/infall.gd): a flat
// ring whose inner gas runs faster than its outer gas, thin and bright at the
// inner edge and torn at the outer one. The side that turns toward the camera
// is brighter, as it is round a real black hole.
// The mesh is a ring in XZ: UV.x goes once round it, UV.y from the inner edge
// (0) to the outer one (1).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.62, 0.22, 0.02, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.60, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.90, 0.68, 1.0);
// How far it has turned (radians), how bright and how far out it reaches (0..1).
uniform float turn = 0.0;
uniform float power = 1.0;
uniform float reach = 1.0;
// A strip torn out of it: where (radians) and how much is gone (0..1).
uniform float gap_at = 0.0;
uniform float gap = 0.0;

varying vec3 along;
varying vec3 here;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, wrap);
	float b = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x),
			mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void vertex() {
	float a = UV.x * TAU;
	VERTEX.y += 0.010 * sin(a * 3.0 - turn * 2.0) * UV.y;
	along = normalize((MODEL_MATRIX * vec4(cos(a), 0.0, -sin(a), 0.0)).xyz);
	here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = UV.y / max(reach, 0.05);
	float a = UV.x;
	float spun = a - turn / TAU;
	// Long streaks wound round the ring, finer and quicker toward the middle.
	float s = 0.50 * noise(vec2(spun * 8.0 + r * 2.4, r * 6.0), 8.0)
			+ 0.32 * noise(vec2((spun - turn * 0.06) * 18.0 + r * 5.0, r * 13.0 + 7.0), 18.0)
			+ 0.18 * noise(vec2((spun - turn * 0.11) * 40.0 + r * 9.0, r * 26.0 + 3.0), 40.0);
	float torn = r + 0.30 * (s - 0.5);
	float gas = smoothstep(0.0, 0.07, r) * (1.0 - smoothstep(0.55, 1.0, torn)) * (0.30 + 1.25 * s * s * 1.6);
	float rim = exp(-pow((r - 0.055) / 0.030, 2.0));
	vec3 to_eye = normalize(INV_VIEW_MATRIX[3].xyz - here);
	float toward = 1.0 + 0.75 * dot(normalize(along), to_eye);
	float near_gap = abs(fract(a - gap_at / TAU + 0.5) - 0.5) * TAU;
	float cut = 1.0 - gap * (1.0 - smoothstep(0.55, 0.95, near_gap + 0.35 * (s - 0.5))) * smoothstep(0.10, 0.30, r);
	float light = gas * toward * cut;
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.05, 0.55, light));
	col = mix(col, hot.rgb, smoothstep(0.95, 1.9, light + 0.25 * (1.0 - r)));
	float bright = min(light, 1.4) * 1.1;
	float ring = rim * (0.55 + 0.75 * toward);
	ALBEDO = (col * bright + hot.rgb * ring * 1.25) * power;
	ALPHA = clamp(light * 0.62 + ring * 0.7, 0.0, 0.88) * clamp(power, 0.0, 1.0);
	if (ALPHA < 0.004) {
		discard;
	}
}
