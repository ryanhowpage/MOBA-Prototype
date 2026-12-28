shader_type spatial;
// The little twister Gyre throws: a cone of dust wound into bands that turn
// round it and slide back toward its wide end. UV.x runs round, UV.y from the
// point (0) to the wide end (0.5, a cylinder's side has half the picture).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 dark : source_color;
uniform vec4 mid : source_color;
uniform vec4 light : source_color;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Noise that meets itself after `wrap` steps round the cone.
float noise(vec2 p, float wrap) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, wrap);
	float b = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x),
			mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	float along = 1.0 - 2.0 * UV.y;
	float turn = UV.x + TIME * 2.2 + along * 1.6;
	float wall = 0.65 * noise(vec2(turn * 6.0, along * 7.0 + TIME * 5.0), 6.0)
			+ 0.35 * noise(vec2(turn * 14.0, along * 18.0 + TIME * 9.0), 14.0);
	float band = 0.5 + 0.5 * sin(TAU * (2.0 * turn - along * 2.5));
	float thick = smoothstep(0.25, 0.85, 0.55 * wall + 0.6 * band);
	float edge = abs(dot(NORMAL, VIEW));
	ALBEDO = mix(mix(dark.rgb, mid.rgb, smoothstep(0.05, 0.85, thick)), light.rgb, smoothstep(0.8, 1.0, thick));
	// Frayed at the wide end, dense at the point.
	float frayed = smoothstep(0.0, 0.4, along - 0.35 * wall + 0.02);
	ALPHA = clamp((0.12 + 0.9 * thick) * frayed * mix(0.65, 1.0, edge), 0.0, 1.0);
}
