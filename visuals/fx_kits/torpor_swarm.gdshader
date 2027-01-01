shader_type spatial;
// Torpor's moths turning around a spot (SwarmFx.circle places them, with
// fx_swarm.gdshader's settings). They beat slower than bees and drift.
// INSTANCE_CUSTOM is (delay, where on the lap, seed, size).
render_mode cull_disabled, shadows_disabled;

#include "res://visuals/fx_kits/torpor_moth.gdshaderinc"

uniform vec4 light : source_color = vec4(0.8, 0.95, 0.3, 1.0);
uniform float glow = 1.6;
uniform float age = 0.0;
uniform float life = 1.0;
// How wide the laps are when it starts and when it ends, how high the swarm
// hangs, how thick it is, and laps a second.
uniform vec2 wide = vec2(1.0, 1.0);
uniform float high = 1.0;
uniform float deep = 0.6;
uniform float laps = 0.8;
uniform float climb = 0.0;

varying float wing;

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.z;
	float u = clamp(t / max(life - INSTANCE_CUSTOM.x, 0.05), 0.0, 1.0);
	float here = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(life - 0.18, life, age));
	float way = seed > 0.5 ? -1.0 : 1.0;
	float a = INSTANCE_CUSTOM.y * 6.2831853 + way * t * laps * 6.2831853 * (0.8 + 0.4 * fract(seed * 7.0));
	float r = mix(wide.x, wide.y, 1.0 - (1.0 - u) * (1.0 - u)) * (0.75 + 0.5 * fract(seed * 13.0));
	r += 0.09 * sin(t * 4.0 + seed * 30.0);
	vec3 at = vec3(cos(a) * r, high + deep * (fract(seed * 5.0) - 0.5) + 0.08 * sin(t * 5.0 + seed * 50.0) + climb * t, sin(a) * r);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	wing = COLOR.b;
	v.y += wing * abs(v.x) * (0.25 + 0.75 * sin(TIME * 26.0 + seed * 20.0));
	// Nose (+Z) along the lap.
	vec3 fwd = vec3(-sin(a), 0.0, cos(a)) * way;
	mat3 face = mat3(cross(vec3(0.0, 1.0, 0.0), fwd), vec3(0.0, 1.0, 0.0), fwd);
	VERTEX = at + face * v * INSTANCE_CUSTOM.w * here;
	NORMAL = face * n;
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float shine;
	ALBEDO = moth_paint(UV, wing, shine);
	ROUGHNESS = 0.8;
	EMISSION = light.rgb * ALBEDO * shine * glow;
}
