shader_type spatial;
// Embers, sparks, snow and spores (visuals/model_fx.gd): small bright points
// thrown from an opening, worked out from the clock like the gas. Instance
// axes: Y the way they fly and how far, X their size, Z how wide they scatter.
// INSTANCE_CUSTOM is (seed, power, weight, ring): a weight below 0 rises.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

uniform float life = 1.0;
// Stretches a spark along its flight.
uniform float streak = 0.0;

varying float age;
varying float blink;

vec3 path(mat4 m, float a, vec3 wind, float weight, vec2 odd) {
	float far = length(m[1].xyz);
	vec3 axis = m[1].xyz / max(far, 0.0001);
	vec3 side = normalize(cross(axis, vec3(0.31, 0.2, 0.93)));
	float turn = odd.x * 6.283;
	vec3 spray = (side * cos(turn) + cross(axis, side) * sin(turn)) * length(m[2].xyz) * (0.3 + 0.7 * odd.y);
	return m[3].xyz + axis * far * a * (1.3 - 0.3 * a) * (0.6 + 0.6 * odd.y) + spray * sqrt(a)
			- vec3(0.0, weight * far * a * a, 0.0) + wind * a
			+ side * sin(a * 7.0 + turn) * 0.04 * far;
}

void vertex() {
	seed = INSTANCE_CUSTOM.x + UV2.y;
	power = INSTANCE_CUSTOM.y;
	float turn = TIME / life + UV2.x + INSTANCE_CUSTOM.x;
	age = fract(turn);
	vec2 odd = vec2(hash(vec2(floor(turn), seed * 17.0)), hash(vec2(seed * 29.0, floor(turn))));
	blink = 0.7 + 0.3 * sin(TIME * 23.0 + seed * 40.0);
	mat4 m = MODEL_MATRIX;
	m[3].xyz += on_ring(m, vec2(UV2.y * 7.0, odd.x), INSTANCE_CUSTOM.w);
	vec3 a = path(m, age, COLOR.xyz, INSTANCE_CUSTOM.z, odd);
	vec3 b = path(m, age + 0.04, COLOR.xyz, INSTANCE_CUSTOM.z, odd);
	// Fewer fly when it dies down.
	float size = length(MODEL_MATRIX[0].xyz) * (0.6 + 0.8 * odd.y) * step(odd.x, 0.25 + power * 0.75);
	vec3 va = (VIEW_MATRIX * vec4(a, 1.0)).xyz;
	vec3 vb = (VIEW_MATRIX * vec4(b, 1.0)).xyz;
	vec2 dir = normalize(vb.xy - va.xy + vec2(0.0001, 0.0));
	vec2 q = vec2(VERTEX.x, VERTEX.y - 0.5) * size;
	q.x *= 1.0 + streak * 4.0;
	VERTEX = va + vec3(dir * q.x + vec2(-dir.y, dir.x) * q.y, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float core = smoothstep(0.55, 0.1, r);
	float haze = exp(-r * 3.5) * smoothstep(1.0, 0.7, r);
	float k = smoothstep(0.0, 0.08, age) * (1.0 - age * age) * blink;
	vec3 col = mix(hot.rgb * 2.2, mid.rgb * 1.6, smoothstep(0.0, 0.6, age));
	ALBEDO = (col * core + deep.rgb * haze * 0.8) * k;
	ALPHA = core * 0.6 * k;
}
