shader_type spatial;
// The light a flyer leaves behind it (visuals/flock_fx.gd): a soft ribbon along
// the path it just flew, turned to face the camera.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform vec4 deep : source_color = vec4(0.6, 0.1, 0.4, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.3, 0.65, 1.0);
uniform vec4 hot : source_color = vec4(1.0);
// Seconds of flight it shows, and its width as a share of the flyer's size.
uniform float tail = 0.16;
uniform float thick = 0.5;
uniform float strength = 1.0;

#include "res://visuals/shaders/fx_flock_path.gdshaderinc"

varying float shown;

void vertex() {
	float secs = max(INSTANCE_CUSTOM.y, 0.05);
	float seed = INSTANCE_CUSTOM.z;
	float t = clock(age - INSTANCE_CUSTOM.x, secs);
	shown = t >= 0.0 ? smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(life - 0.2, life, age)) : 0.0;
	if (circling < 0.5) {
		shown *= hold > 0.5 ? 1.0 - smoothstep(secs, secs + tail, t) : 1.0 - smoothstep(secs - 0.05, secs, t);
	}
	float then = max(t - UV.x * tail, 0.0);
	vec3 at = flown(MODEL_MATRIX, then, secs, seed);
	vec3 way = flown(MODEL_MATRIX, then + 0.02, secs, seed) - at + vec3(1e-5);
	vec3 side = normalize(cross(way, normalize(CAMERA_POSITION_WORLD - at)) + vec3(1e-6));
	at += side * (UV.y * 2.0 - 1.0) * INSTANCE_CUSTOM.w * thick * 0.5 * (1.0 - 0.7 * UV.x) * step(0.001, shown);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (shown <= 0.0) {
		discard;
	}
	float d = abs(UV.y * 2.0 - 1.0);
	float halo = pow(max(1.0 - d, 0.00001), 1.8);
	float core = exp(-d * d * 30.0) * pow(max(1.0 - UV.x, 0.00001), 2.0);
	float a = (halo * 0.7 + core * 0.5) * pow(max(1.0 - UV.x, 0.00001), 1.4) * shown * strength;
	vec3 col = mix(mix(deep.rgb, mid.rgb * 1.5, smoothstep(0.1, 0.6, halo)), hot.rgb * 2.0, core * 0.8);
	ALBEDO = col * a;
	ALPHA = clamp(a * 0.8, 0.0, 1.0);
}
