shader_type spatial;
// Tear Off (visuals/fx_kits/infall.gd): the strip of gas she rips off her disc,
// swept across the arc from one side to the other. The front of the sweep is
// solid and bright; behind it the gas frays into streaks and goes out.
// The mesh is a fan in XZ: UV.x goes along the sweep, UV.y from the inner
// edge (0) to the outer one (1).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.62, 0.22, 0.02, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.60, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.90, 0.68, 1.0);
uniform float age = 0.0;
// Seconds the front takes to cross, and seconds the gas lasts behind it.
uniform float cross_time = 0.16;
uniform float linger = 0.42;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	// The strip lifts off the deck as it is dragged round.
	float since = age - UV.x * cross_time;
	VERTEX.y += 0.55 * UV.y * (1.0 - UV.y * 0.6) * clamp(since * 7.0, 0.0, 1.0) * exp(-max(since, 0.0) * 2.0);
}

void fragment() {
	float since = age - UV.x * cross_time;
	if (since < 0.0) {
		discard;
	}
	float gone = clamp(since / linger, 0.0, 1.0);
	float streak = 0.6 * noise(vec2(UV.x * 7.0 - age * 9.0, UV.y * 15.0)) + 0.4 * noise(vec2(UV.x * 16.0 - age * 15.0, UV.y * 34.0));
	// Smooth and thick at the outer rim, torn at the inner side.
	float torn = UV.y + 0.45 * (streak - 0.5);
	float body = smoothstep(0.30 + 0.55 * gone, 0.62 + 0.45 * gone, torn) * (1.0 - smoothstep(0.93, 1.0, UV.y));
	float rags = smoothstep(gone * 0.95, gone * 0.95 + 0.30, streak + 0.12);
	float front = exp(-since * 26.0) * smoothstep(0.10, 0.35, UV.y);
	float rim = exp(-pow((UV.y - 0.90) / 0.035, 2.0)) * (1.0 - gone);
	float light = body * rags * (1.0 - gone * 0.75) + front + rim * 0.9;
	vec3 col = mix(deep.rgb, mid.rgb, smoothstep(0.05, 0.45, light));
	col = mix(col, hot.rgb, smoothstep(0.75, 1.5, light));
	ALBEDO = col * min(light, 1.7);
	ALPHA = clamp(light * 0.8, 0.0, 0.9);
	if (ALPHA < 0.01) {
		discard;
	}
}
