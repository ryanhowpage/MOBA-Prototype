shader_type spatial;
// A curtain of northern light (heaven.gd): bright along its lower edge, drawn
// up into rays that fade away at the top. UV.x runs along it, UV.y up it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 low : source_color = vec4(0.56, 0.39, 1.0, 1.0);
uniform vec4 mid : source_color = vec4(0.35, 0.70, 1.0, 1.0);
uniform vec4 high : source_color = vec4(1.0, 0.54, 0.86, 1.0);
uniform float age = 0.0;
uniform float life = 1.0;
uniform float opens = 0.18;
uniform float shuts = 0.35;
uniform float power = 1.0;
// How many meters long it is, so that its rays keep their width.
uniform float far = 2.0;
// How far its folds sway, in meters.
uniform float sway = 0.12;
// How much of either end fades out; 0 joins it to the next one.
uniform float hem = 0.05;

float hash(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float noise(float p) {
	float i = floor(p);
	float f = fract(p);
	return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f));
}

void vertex() {
	float up = 1.0 - pow(1.0 - clamp(age / max(opens, 0.01), 0.0, 1.0), 2.0);
	VERTEX.y *= 0.15 + 0.85 * up;
	VERTEX += NORMAL * sway * sin(UV.x * far * 2.3 + age * 2.6 + UV.y * 1.4) * (0.4 + 0.6 * UV.y);
}

void fragment() {
	float x = UV.x * far;
	float v = UV.y;
	float ray = 0.35 + 0.65 * noise(x * 5.0 + age * 1.3) * (0.55 + 0.45 * noise(x * 13.0 - age * 2.1));
	float tall = 0.55 + 0.45 * noise(x * 2.1 + 7.0 + age * 0.8);
	float body = 1.0 - smoothstep(0.10, tall, v);
	float edge = exp(-pow((v - 0.05) / 0.045, 2.0));
	vec3 col = mix(low.rgb, mid.rgb, smoothstep(0.05, 0.42, v));
	col = mix(col, high.rgb, smoothstep(0.38, 0.85, v));
	float ends = hem <= 0.0 ? 1.0 : smoothstep(0.0, hem, UV.x) * (1.0 - smoothstep(1.0 - hem, 1.0, UV.x));
	float on = clamp(age / max(opens, 0.01), 0.0, 1.0) * clamp((life - age) / max(shuts, 0.01), 0.0, 1.0);
	float a = (body * ray * 0.85 + edge * 0.9) * smoothstep(0.0, 0.02, v) * ends * on * power;
	ALBEDO = (col + vec3(0.35) * edge) * a;
}
