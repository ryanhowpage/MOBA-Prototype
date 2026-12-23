shader_type spatial;
// Stampede's lane on the deck: where the herd will run, and which way. UV.y
// runs from its start (0) to its end (1); `size` is its width and length in
// meters. `front` is how far the herd has come (0 to 1, below 0 before it).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.5, 0.35, 0.9, 1.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.85, 0.2, 1.0);
uniform vec4 team_color : source_color = vec4(0.3, 0.6, 1.0, 1.0);
uniform vec2 size = vec2(5.0, 13.0);
uniform float front = -1.0;
uniform float shown = 0.0;
uniform float hostile = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 m = vec2((UV.x - 0.5) * size.x, UV.y * size.y);
	float side = size.x * 0.5 - abs(m.x);
	float end = min(m.y, size.y - m.y);
	float d = min(side, end);
	float dash = step(0.42, fract((side < end ? m.y : m.x) / 0.7 - TIME * 0.8));
	float rim = smoothstep(0.24, 0.21, d) * smoothstep(0.13, 0.16, d);
	float band = smoothstep(0.11, 0.08, d) * (hostile > 0.5 ? 0.8 + 0.2 * sin(TIME * 7.0) : 0.6);
	// Chevrons sweep the way the herd runs.
	float v = fract((m.y + abs(m.x) * 0.5) / 1.6 - TIME * 1.7);
	float chev = smoothstep(0.62, 0.72, v) * smoothstep(0.98, 0.9, v) * smoothstep(0.3, 1.0, side) * 0.4;
	// Dust hugs the deck where they have passed.
	float dust = smoothstep(0.35, 0.8, noise(m * 1.3 + vec2(0.0, -TIME * 1.2)) * 0.6 + noise(m * 3.1) * 0.4);
	float past = smoothstep(front + 0.02, front - 0.06, UV.y);
	float body = 0.13 + chev * (1.0 - past) + past * dust * 0.55 * smoothstep(0.0, 0.8, d);
	vec3 col = color.rgb;
	float alpha = body;
	alpha = max(alpha, smoothstep(0.3, 0.26, d) * 0.55);
	col = mix(col, vec3(0.02, 0.01, 0.05), smoothstep(0.3, 0.26, d));
	col = mix(col, edge_color.rgb * 1.4, rim * dash);
	alpha = max(alpha, rim * dash);
	col = mix(col, team_color.rgb * 1.2, band);
	alpha = max(alpha, band);
	ALBEDO = col;
	ALPHA = clamp(alpha * shown, 0.0, 1.0);
}
