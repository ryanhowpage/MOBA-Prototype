shader_type spatial;
// Small solid flyers for ability effects (visuals/flock_fx.gd): drones and
// robot crows on attack runs or circling. They face the way they fly and bank
// into turns. COLOR.r marks lights, COLOR.g the second paint, COLOR.b wings.
render_mode cull_disabled, skip_vertex_transform;

uniform vec4 body : source_color = vec4(0.12, 0.13, 0.18, 1.0);
uniform vec4 trim : source_color = vec4(0.4, 0.4, 0.5, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.3, 0.65, 1.0);
uniform float glow = 2.6;
// How hard its wings beat.
uniform float flap = 0.0;

#include "res://visuals/shaders/fx_flock_path.gdshaderinc"

varying vec3 parts;

void vertex() {
	float secs = max(INSTANCE_CUSTOM.y, 0.05);
	float seed = INSTANCE_CUSTOM.z;
	float t = clock(age - INSTANCE_CUSTOM.x, secs);
	float grown = 0.0;
	vec3 at = MODEL_MATRIX[3].xyz;
	mat3 face = mat3(1.0);
	parts = COLOR.rgb;
	if (t >= 0.0) {
		at = flown(MODEL_MATRIX, t, secs, seed);
		vec3 ahead = flown(MODEL_MATRIX, t + 0.03, secs, seed);
		vec3 before = flown(MODEL_MATRIX, max(t - 0.03, 0.0), secs, seed);
		vec3 way = ahead - before + vec3(1e-4, 0.0, 1e-4);
		vec3 fwd = normalize(way);
		vec3 turn = (ahead - at) - (at - before);
		vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), fwd) + vec3(1e-5));
		// Leans into the curve.
		float bank = clamp(dot(turn, right) * 14.0, -0.9, 0.9);
		vec3 top = normalize(cross(fwd, right) + right * bank);
		face = mat3(cross(top, fwd), top, fwd);
		grown = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(life - 0.15, life, age));
		if (circling < 0.5 && hold < 0.5) {
			grown *= 1.0 - smoothstep(secs - 0.07, secs, t);
		}
	}
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float beat = sin(age * 34.0 + seed * 20.0) * flap * COLOR.b;
	v.y += abs(v.x) * beat;
	n = normalize(n + vec3(-sign(v.x) * beat, 0.0, 0.0));
	VERTEX = (VIEW_MATRIX * vec4(at + face * v * INSTANCE_CUSTOM.w * grown, 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * (face * n));
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = mix(mix(body.rgb, trim.rgb, parts.g), light.rgb, parts.r);
	ROUGHNESS = 0.38;
	METALLIC = 0.25 * (1.0 - parts.r);
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	EMISSION = light.rgb * (glow * parts.r + 0.35 * edge) + trim.rgb * 0.12 * parts.g;
}
