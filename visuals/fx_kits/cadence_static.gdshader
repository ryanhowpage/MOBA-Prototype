shader_type spatial;
// The wall of static that Cadence's E pushes ahead of it: rows of torn signal
// over a soft glow, brightest at its foot and gone before its top edge. UV.x
// runs across the wall, UV.y down it.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.1, 0.45, 0.7, 1.0);
uniform vec4 mid : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform vec4 hot : source_color = vec4(0.95, 0.9, 1.0, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(float x, float seed) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(vec2(i, seed)), hash(vec2(i + 1.0, seed)), f);
}

void fragment() {
	float tick = floor(TIME * 22.0);
	float up = 1.0 - UV.y;
	// Rows slip sideways like a picture that has lost its signal.
	float row = floor(up * 13.0);
	float slip = (hash(vec2(row, tick)) - 0.5) * 0.16 * step(0.55, hash(vec2(row + 7.0, tick)));
	float x = UV.x + slip;
	float ends = smoothstep(0.0, 0.14, x) * smoothstep(1.0, 0.86, x);
	float top = 0.62 + 0.3 * noise(x * 7.0 + tick * 0.7, 3.0);
	float body = ends * smoothstep(top, top - 0.4, up);
	float grain = hash(vec2(floor(x * 46.0), floor(up * 34.0)) + tick);
	float snow = smoothstep(0.7, 1.0, grain) * (0.4 + 0.6 * hash(vec2(row, tick + 3.0)));
	// Three live lines jump across it.
	float wire = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float y = 0.16 + 0.24 * k + 0.17 * (noise(x * 9.0 + tick * 1.7, k + 11.0) - 0.5) + 0.06 * (noise(x * 31.0 + tick, k + 5.0) - 0.5);
		float d = abs(up - y);
		wire += exp(-d * d * 2600.0) + 0.35 * exp(-d * d * 220.0);
	}
	wire *= ends;
	vec3 col = mix(deep.rgb, mid.rgb, body) * body * 0.42;
	col += mid.rgb * snow * body * 0.9;
	col += mix(mid.rgb, hot.rgb * 1.9, clamp(wire, 0.0, 1.0)) * wire * 0.9;
	ALBEDO = col;
	ALPHA = clamp(body * 0.3 + wire * 0.5 + snow * body * 0.3, 0.0, 1.0);
}
