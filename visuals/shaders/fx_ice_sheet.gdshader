shader_type spatial;
// A strip of ice frozen onto the deck, with frost feathering off its edges
// (Oort's Glide). UV covers the strip; `size` is its width and length in m.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 deep : source_color = vec4(0.16, 0.50, 0.62, 1.0);
uniform vec4 pale : source_color = vec4(0.87, 0.97, 1.0, 1.0);
uniform vec2 size = vec2(1.6, 4.0);
uniform float age = 0.0;
uniform float life = 2.5;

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

// How near `p` is to a crack between plates of ice.
float cracks(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			float d = length(c + vec2(hash(c), hash(c + 7.3)) - p);
			if (d < first) {
				second = first;
				first = d;
			} else {
				second = min(second, d);
			}
		}
	}
	return 1.0 - smoothstep(0.0, 0.07, second - first);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	float n = 0.65 * noise(p * 3.2) + 0.35 * noise(p * 9.0);
	// Meters to the nearest side, eaten into by frost.
	float in_x = size.x * 0.5 - abs(p.x);
	float in_y = size.y * 0.5 - abs(p.y);
	float side = min(in_x, in_y) - 0.30 * n;
	// Freezes from the start of the dash to its end, thaws from the edges in.
	float grown = smoothstep(0.0, 0.7, age * 16.0 - UV.y * size.y);
	float thaw = smoothstep(life - 0.6, life, age);
	side -= thaw * (0.35 + 0.5 * n);
	float a = smoothstep(0.0, 0.16, side) * grown * (1.0 - thaw * thaw);
	float rim = 1.0 - smoothstep(0.04, 0.42, side);
	float crack = cracks(p * vec2(1.7, 1.15) + 3.0) * smoothstep(0.1, 0.3, side);
	// Two skate cuts down the middle, and a light sliding over it all.
	float cut = 1.0 - smoothstep(0.0, 0.03, abs(abs(p.x + 0.05 * sin(p.y * 1.7)) - 0.17));
	float sheen = smoothstep(0.75, 1.0, sin((p.x + p.y) * 1.5 - TIME * 1.6)) * 0.35;
	float white = clamp(0.25 * n + 0.75 * rim + 0.55 * crack + 0.5 * cut + sheen, 0.0, 1.0);
	ALBEDO = mix(deep.rgb, pale.rgb * 1.12, white);
	ALPHA = a * mix(0.55, 0.92, white);
}
