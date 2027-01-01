shader_type spatial;
// Prints in The Spire's snow (visuals/snow_prints.gd). One MultiMesh draws
// them all. Each is a hollow: the trodden snow is darker and its sides are
// lit like the drifts round it, so it has no color or glow of its own.
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Seconds on the prints' own clock.
uniform float now = 0.0;
// The deck's own frost map (SpireLook): red is how much snow lies there.
uniform sampler2D frost_map : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 frost_size = vec2(134.2, 47.0);
uniform vec3 snow_col : source_color = vec3(0.52, 0.59, 0.65);
uniform vec3 deck_col : source_color = vec3(0.28, 0.32, 0.37);

// Kind (0 boot, 1 round, 2 wheel track), side (1 left, -1 right), when it was
// laid, seconds it lasts.
varying flat vec4 print;
varying vec2 at;
varying vec2 half_size;
varying vec2 ground;
varying flat vec2 right;
varying flat vec2 ahead;

void vertex() {
	print = INSTANCE_CUSTOM;
	half_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX.xz;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	right = normalize(MODEL_MATRIX[0].xz);
	ahead = normalize(MODEL_MATRIX[2].xz);
}

// How deep the print is at `p` (-1 to 1 across and along it): 0 outside.
float deep(vec2 p) {
	if (print.x > 1.5) {
		// Two wheels, with the bars of their tread.
		float w = abs(abs(p.x) - 0.74) / 0.22;
		float bars = 0.55 + 0.45 * smoothstep(0.2, 0.5, abs(fract(p.y * 2.0) - 0.5) * 2.0);
		return (1.0 - smoothstep(0.7, 1.0, w)) * bars;
	}
	if (print.x > 0.5) {
		return 1.0 - smoothstep(0.55, 0.95, length(p));
	}
	// A sole and a heel, the sole turned out a little.
	vec2 s = (p - vec2(0.06 * print.y, 0.3)) / vec2(0.84, 0.6);
	vec2 h = (p - vec2(0.0, -0.62)) / vec2(0.62, 0.32);
	return max(1.0 - smoothstep(0.7, 1.0, length(s)), 1.0 - smoothstep(0.65, 1.0, length(h)));
}

void fragment() {
	float age = (now - print.z) / max(print.w, 0.01);
	if (age < 0.0 || age >= 1.0) {
		discard;
	}
	float lies = smoothstep(0.42, 0.7, texture(frost_map, ground / frost_size + 0.5).r);
	float d = deep(at);
	// Wind fills it in.
	float stays = 1.0 - smoothstep(0.45, 1.0, age);
	vec2 e = 0.02 / half_size;
	vec2 slope = vec2(deep(at + vec2(e.x, 0.0)) - deep(at - vec2(e.x, 0.0)), deep(at + vec2(0.0, e.y)) - deep(at - vec2(0.0, e.y)));
	vec2 tilt = (right * slope.x + ahead * slope.y) * 0.9 * stays;
	NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x, 1.0, tilt.y, 0.0)).xyz);
	float rim = clamp(length(slope) * 0.7, 0.0, 1.0);
	ALBEDO = mix(deck_col * 0.42, snow_col, rim * 0.5);
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	ALPHA = clamp(d + rim * 0.35, 0.0, 1.0) * lies * stays * 0.9;
}
