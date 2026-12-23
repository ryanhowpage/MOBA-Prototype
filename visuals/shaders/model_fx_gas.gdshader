shader_type spatial;
// Steam, smoke, mist and glowing gas (visuals/model_fx.gd). Every puff's life
// is worked out here from the clock, so nothing is simulated: it leaves its
// opening, swells, thins and drifts off, and is left behind when the Voyager
// moves. Instance axes: Y the way it blows and how far, X its first size, Z
// its last. INSTANCE_CUSTOM is (seed, power, how far it bends upward, ring).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

#include "res://visuals/shaders/fx_flame_shape.gdshaderinc"
#include "res://visuals/shaders/model_fx.gdshaderinc"

// Seconds one puff lasts.
uniform float life = 1.6;
// 0 covers what is behind it (smoke, steam), 1 only adds light (plasma gas).
uniform float glow = 0.0;
uniform float dense = 0.6;

varying float age;

void vertex() {
	seed = INSTANCE_CUSTOM.x + UV2.y;
	power = INSTANCE_CUSTOM.y;
	float turn = TIME / life + UV2.x + INSTANCE_CUSTOM.x;
	age = fract(turn);
	float odd = hash(vec2(floor(turn), seed * 17.0));
	float odd2 = hash(vec2(seed * 29.0, floor(turn)));
	seed = seed * 10.0 + odd * 31.0;
	float far = length(MODEL_MATRIX[1].xyz) * (0.45 + 0.55 * power);
	vec3 axis = normalize(MODEL_MATRIX[1].xyz + vec3(0.0001, 0.0, 0.0));
	// Fast out of the opening, then slowing as it spreads.
	float gone = 1.0 - (1.0 - age) * (1.0 - age);
	vec3 way = normalize(mix(axis, vec3(0.0, 1.0, 0.0), INSTANCE_CUSTOM.z * age));
	vec3 side = normalize(cross(way, vec3(0.31, 0.2, 0.93)));
	vec3 cross_side = cross(way, side);
	float fan = 0.28 * far * gone;
	vec3 at = MODEL_MATRIX[3].xyz + on_ring(MODEL_MATRIX, vec2(UV2.y * 7.0, odd), INSTANCE_CUSTOM.w * sqrt(odd2)) + way * far * gone + COLOR.xyz * age
			+ (side * (odd - 0.5) + cross_side * (odd2 - 0.5)) * fan
			+ side * sin(age * 5.0 + odd * 6.3) * 0.05 * far;
	float size = mix(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz), sqrt(age)) * (0.8 + 0.4 * odd2);
	float spin = (odd - 0.5) * (2.0 + age * 2.0);
	vec2 q = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * vec2(VERTEX.x, VERTEX.y - 0.5) * size;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(q, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = 0.55 * noise(p * 1.7 + seed + vec2(0.0, TIME * 0.35)) + 0.30 * noise(p * 3.6 - seed - TIME * 0.4) + 0.15 * noise(p * 8.0 + seed);
	// A billow, not a disc: the noise eats its edge, more as it ages.
	float body = 1.0 - r * (0.95 + 0.25 * age) - (n - 0.5) * (1.5 + 0.4 * age);
	float thick = smoothstep(0.0, 0.55, body) * smoothstep(1.0, 0.75, r);
	thick *= smoothstep(0.0, 0.12, age) * pow(1.0 - age, 1.1) * dense * min(power, 1.5);
	if (thick <= 0.004) {
		discard;
	}
	// Lit from above, thicker folds darker; hottest where it leaves.
	float lit = clamp(0.55 - 0.35 * p.y + (0.5 - n) * 0.9, 0.0, 1.0);
	vec3 col = mix(deep.rgb, mid.rgb, lit);
	col = mix(col, hot.rgb * (1.0 + glow), smoothstep(0.35, 0.0, age) * hot.a);
	thick = min(thick, 1.0);
	ALBEDO = col * thick * (1.0 + 0.8 * glow);
	ALPHA = thick * (1.0 - 0.85 * glow);
}
