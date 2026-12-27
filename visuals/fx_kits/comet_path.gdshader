shader_type spatial;
// The sheet of ice Long Burn leaves on the deck (visuals/fx_kits/comet.gd):
// clouded blue ice, cracked across, with frost creeping in from its edges.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 size = vec2(1.6, 6.0);
uniform float shown = 1.0;
uniform vec4 deep : source_color = vec4(0.10, 0.45, 0.50, 1.0);
uniform vec4 pale : source_color = vec4(0.80, 0.99, 1.0, 1.0);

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
	vec2 p = UV * size;
	// Distance to the edge in meters, eaten into by frost.
	float in_side = min(p.x, size.x - p.x);
	float in_end = min(p.y, size.y - p.y);
	float edge = min(in_side, in_end * 0.6) - 0.16 * noise(p * 6.0);
	float cloud = 0.6 * noise(p * 2.1) + 0.4 * noise(p * 5.3 + 3.0);
	// Cracks: where two cell borders of the noise meet.
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(noise(p * 1.7 + 9.0) - 0.5));
	crack = max(crack, 0.6 * (1.0 - smoothstep(0.0, 0.05, abs(noise(p * 3.6 + 4.0) - 0.5))));
	float rime = 1.0 - smoothstep(0.0, 0.32, edge);
	vec3 col = mix(deep.rgb, pale.rgb, 0.25 + 0.4 * cloud);
	col = mix(col, pale.rgb * 1.25, clamp(max(crack * 0.75, rime * 0.8), 0.0, 1.0));
	// A glint sliding along it.
	col += pale.rgb * 0.5 * pow(max(sin(p.y * 0.9 - TIME * 1.6 + cloud * 2.0), 0.00001), 24.0);
	ALBEDO = col;
	ALPHA = smoothstep(0.0, 0.10, edge) * (0.45 + 0.35 * max(crack, rime)) * shown;
}
