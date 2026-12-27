shader_type spatial;
// Blade strokes for ability effects (visuals/stroke_fx.gd): a crescent that is
// drawn from one end to the other, bright along the cutting edge, and cools
// into streaks behind it. UV.x runs along the stroke, UV.y from its inside to
// its edge. INSTANCE_CUSTOM is (delay, life, seed, -) in seconds.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.15, 0.08, 0.4, 1.0);
uniform vec4 mid : source_color = vec4(0.55, 0.45, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(0.95, 0.95, 1.0, 1.0);
uniform float age = 0.0;
// Share of its life the stroke takes.
uniform float draw = 0.35;
// How much it hides what is behind: near 1 is a cut full of darkness.
uniform float cover = 0.35;
uniform float power = 1.0;

varying float t;
varying float seed;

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

void vertex() {
	t = (age - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.y, 0.05);
	seed = INSTANCE_CUSTOM.z;
	VERTEX *= t > 0.0 && t < 1.0 ? 0.92 + 0.08 * smoothstep(0.0, 0.5, t) : 0.0;
}

void fragment() {
	// pow() of zero or less may be not a number, and one such pixel fills the
	// screen through the bloom, so v is clamped and squares are written out.
	float v = clamp(UV.y, 0.001, 1.0);
	float left = 1.0 - clamp(t / max(draw, 0.001), 0.0, 1.0);
	float front = 1.15 * (1.0 - left * left);
	float behind = front - UV.x;
	float drawn = smoothstep(0.0, 0.05, behind);
	float gone = smoothstep(draw, 1.0, t);
	float ends = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
	float streak = noise(vec2(UV.x * 5.0 - t * 2.0 + seed * 9.0, v * 13.0 + seed * 5.0));
	float body = pow(v, 1.6) * mix(1.0, streak * 1.5, 0.35 + 0.65 * gone) * smoothstep(1.0, 0.9, v);
	float tail = exp(-max(behind, 0.0) * 1.5);
	float off = (v - 0.90) / 0.055;
	float edge = exp(-off * off);
	float near = behind / 0.07;
	float tip = exp(-near * near) * pow(v, 1.2) * (1.0 - gone);
	float k = drawn * ends * (1.0 - gone) * power;
	vec3 col = mix(deep.rgb, mid.rgb * 1.3, smoothstep(0.35, 0.95, v)) * body * (0.45 + 0.75 * tail)
			+ hot.rgb * 2.1 * edge * (0.35 + 0.65 * tail) + hot.rgb * 1.6 * tip;
	ALBEDO = col * k;
	ALPHA = clamp((body * cover + edge * 0.7 + tip * 0.6) * k, 0.0, 1.0);
}
