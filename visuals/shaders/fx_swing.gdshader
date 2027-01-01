shader_type spatial;
// The streak a weapon leaves (visuals/attack_fx.gd): brushed light with a hot
// cutting edge that frays from its tail. UV.x runs back along the swing from
// its leading end and UV.y in from the cutting edge; on a front (a bash's
// blow, a wave) UV.x runs round it instead.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.8, 0.5, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.85, 1.0);
// 0 as it is drawn, 1 when nothing is left of it.
uniform float gone = 0.0;
// 0 is crisp steel, 1 a soft sweep of energy.
uniform float soft = 0.0;
uniform float front = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float keep = ALPHA;
	float edge;
	float body;
	float left;
	if (front > 0.5) {
		// Bright at the rim, with rays that run in from it.
		float ray = noise(vec2(u * 44.0, v * 1.2 + gone * 1.5)) * 0.55 + noise(vec2(u * 120.0, v * 2.0 + gone * 2.0)) * 0.45;
		float in_from = max(v - 0.05, 0.0) / mix(0.09, 0.16, soft);
		edge = smoothstep(0.0, 0.05, v) * exp(-in_from * in_from) * (0.45 + 0.8 * ray);
		// It opens in the middle as it spreads.
		body = smoothstep(0.0, 0.05, v) * smoothstep(1.0, 0.25 - 0.2 * gone, v) * (0.12 + 0.95 * ray * ray);
		left = 1.0 - smoothstep(0.0, 0.9, gone * 1.25 - ray * 0.6);
	} else {
		// Brush lines along the way it went.
		float line = noise(vec2(u * 2.0 + 3.0, v * mix(16.0, 7.0, soft))) * 0.7 + noise(vec2(u * 7.0, v * 34.0)) * 0.3;
		float back = max(1.0 - u, 0.0001);
		edge = smoothstep(0.0, 0.05, v) * (1.0 - smoothstep(0.05, mix(0.22, 0.42, soft), v)) * pow(back, 0.7);
		body = smoothstep(0.0, 0.04, v) * pow(max(1.0 - v, 0.0001), mix(1.5, 1.0, soft)) * pow(back, 1.2) * (0.25 + 1.0 * line);
		// It frays from the tail toward the blade.
		left = 1.0 - smoothstep(0.0, 0.40, gone * 1.5 + u * 0.35 * gone - line * 0.55 - back * 0.45);
		left *= smoothstep(0.0, 0.05, u);
	}
	left *= 1.0 - gone * gone;
	// A sweep is thin and gone in a blink, so it burns brighter than a front.
	float burn = mix(1.35, 1.0, front);
	float a = clamp((body * 0.85 + edge) * burn, 0.0, 1.0) * left * keep * color.a;
	if (a < 0.004) {
		discard;
	}
	ALBEDO = (color.rgb * body * 1.5 + hot.rgb * edge * 1.7 * (1.0 - 0.6 * gone)) * burn * left * keep * color.a;
	ALPHA = a * 0.6;
}
