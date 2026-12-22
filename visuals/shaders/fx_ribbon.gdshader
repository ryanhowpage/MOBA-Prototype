shader_type spatial;
// Fire and plasma that runs along a line (visuals/ribbon_fx.gd): arched
// flares, blade slashes, orbits. UV.x runs along the ribbon and UV.y across
// it. It is lit from one end to the other, then shreds and burns out in the
// same order. Same soft glow as fx_flame.gdshader.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.80, 0.27, 0.03, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.55, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.55, 1.0);
uniform float age = 0.0;
// Seconds for the head to run the whole length, how long each part then
// holds, and how long it takes to burn out.
uniform float sweep = 0.15;
uniform float hold = 0.2;
uniform float fade = 0.35;
// 1: a strand that turns to face the camera, NORMAL is the way it runs and
// COLOR.r half its width. 0: a flat blade of light, sharp along UV.y = 1.
uniform float strand = 1.0;
// Curls per length, and how fast they run along it.
uniform float curls = 5.0;
uniform float flow = 2.0;
uniform float power = 1.0;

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
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (strand > 0.5) {
		vec3 along = normalize(mat3(MODEL_MATRIX) * NORMAL);
		vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - at));
		at += side * (UV.y * 2.0 - 1.0) * COLOR.r;
	}
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float u = UV.x;
	float since = age - u * sweep;
	if (since < 0.0) {
		discard;
	}
	float gone = clamp((since - hold) / max(fade, 0.01), 0.0, 1.0);
	float t = TIME;
	float n = 0.55 * noise(vec2(u * curls - t * flow, UV.y * 2.6 + t * 0.4))
			+ 0.30 * noise(vec2(u * curls * 2.3 - t * flow * 1.7, UV.y * 5.5 - t * 0.7))
			+ 0.15 * noise(vec2(u * curls * 5.0 - t * flow * 2.6, UV.y * 11.0));
	float body;
	if (strand > 0.5) {
		float v = UV.y * 2.0 - 1.0;
		v += (noise(vec2(u * curls * 0.8 - t * flow, 3.7)) - 0.5) * 0.55;
		body = 0.72 * (1.0 - abs(v)) - 0.4 * smoothstep(0.75, 1.0, abs(UV.y * 2.0 - 1.0));
	} else {
		// Rises toward the cutting edge, then stops within a hair.
		body = 0.80 * pow(UV.y, 1.6) * (1.0 - smoothstep(0.90, 1.0, UV.y));
	}
	// The head is the hottest part, and both ends are drawn to a point.
	body += 0.20 * exp(-since * 14.0);
	body *= smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.92, u) * power;
	float heat = body - (n - 0.32) * 0.55 - gone * (0.25 + 0.65 * n);
	if (heat <= 0.0) {
		discard;
	}
	vec3 col = mix(deep.rgb * 0.9, mid.rgb * 1.35, smoothstep(0.02, 0.22, heat));
	col = mix(col, hot.rgb * 2.2, smoothstep(0.20, 0.50, heat) * (1.0 - 0.6 * gone));
	float thick = smoothstep(0.0, 0.16, heat) * (1.0 - 0.5 * gone);
	ALBEDO = col * thick;
	ALPHA = thick * mix(0.4, 0.85, smoothstep(0.05, 0.35, heat));
}
