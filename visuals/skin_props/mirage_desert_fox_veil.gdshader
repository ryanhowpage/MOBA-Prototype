shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A sheet of drifting sand: streaks of grains that thin out toward its top and
// sides. UV.x runs across it and UV.y up it.

uniform vec4 dark : source_color = vec4(0.78, 0.55, 0.27, 1.0);
uniform vec4 light : source_color = vec4(1.0, 0.9, 0.68, 1.0);
uniform float power = 0.8;
uniform float drift = 0.35;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(dice(i), dice(i + vec2(1, 0)), f.x), mix(dice(i + vec2(0, 1)), dice(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 run = vec2(UV.x - TIME * drift, UV.y + 0.12 * sin(UV.x * 5.0 + TIME));
	float cloth = soft(run * vec2(4.0, 9.0)) * 0.6 + soft(run * vec2(9.0, 26.0)) * 0.4;
	float grain = step(0.72, dice(floor(run * vec2(150.0, 110.0))));
	float up = 1.0 - smoothstep(0.35 + 0.5 * cloth, 1.0, UV.y);
	float side = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = mix(dark.rgb, light.rgb, clamp(cloth * 0.8 + grain * 0.5, 0.0, 1.0));
	ALPHA = clamp((0.25 + cloth * 0.75 + grain * 0.35) * up * side * power, 0.0, 0.95);
}
