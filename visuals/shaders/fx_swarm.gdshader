shader_type spatial;
// A swarm of small flying things for ability effects (visuals/swarm_fx.gd).
// Every body flies its own lap around the middle, facing the way it goes, and
// beats its wings. INSTANCE_CUSTOM is (delay, where on the lap, seed, size);
// COLOR.r mixes `body` into `light`, which glows, and COLOR.b marks wings.
render_mode cull_disabled, shadows_disabled;

uniform vec4 body : source_color = vec4(0.18, 0.16, 0.10, 1.0);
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
// Rolls end over end instead of flying level (rocks, ice).
uniform float tumble = 0.0;
uniform float climb = 0.0;

varying float tint;
varying float wing;

void vertex() {
	float t = age - INSTANCE_CUSTOM.x;
	float seed = INSTANCE_CUSTOM.z;
	float u = clamp(t / max(life - INSTANCE_CUSTOM.x, 0.05), 0.0, 1.0);
	float here = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(life - 0.18, life, age));
	float way = seed > 0.5 && tumble < 0.5 ? -1.0 : 1.0;
	float a = INSTANCE_CUSTOM.y * 6.2831853 + way * t * laps * 6.2831853 * (0.8 + 0.4 * fract(seed * 7.0));
	float r = mix(wide.x, wide.y, 1.0 - (1.0 - u) * (1.0 - u)) * (0.75 + 0.5 * fract(seed * 13.0));
	r += 0.09 * sin(t * 7.0 + seed * 30.0);
	vec3 at = vec3(cos(a) * r, high + deep * (fract(seed * 5.0) - 0.5) + 0.08 * sin(t * 9.0 + seed * 50.0) + climb * t, sin(a) * r);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	wing = COLOR.b;
	tint = COLOR.r;
	v.y += wing * abs(v.x) * 0.9 * sin(TIME * 70.0 + seed * 20.0);
	if (tumble > 0.5) {
		float k = t * (2.0 + 4.0 * fract(seed * 3.0)) + seed * 9.0;
		mat3 roll = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(k), sin(k)), vec3(0.0, -sin(k), cos(k)));
		v = roll * v;
		n = roll * n;
	}
	// Nose (+Z) along the lap.
	vec3 fwd = vec3(-sin(a), 0.0, cos(a)) * way;
	mat3 face = mat3(cross(vec3(0.0, 1.0, 0.0), fwd), vec3(0.0, 1.0, 0.0), fwd);
	VERTEX = at + face * v * INSTANCE_CUSTOM.w * here;
	NORMAL = face * n;
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = mix(mix(body.rgb, light.rgb, tint), vec3(0.85, 0.92, 0.95), wing);
	ROUGHNESS = 0.4;
	float edge = pow(max(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 0.00001), 2.5);
	EMISSION = light.rgb * glow * (tint * 0.8 + edge * 0.35) * (1.0 - wing) + vec3(0.25) * wing;
}
