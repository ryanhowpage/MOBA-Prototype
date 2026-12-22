// The shape and color of fire, shared by the abilities' flames
// (fx_flame.gdshader) and the ones a Voyager carries (model_fx_flame.gdshader).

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

// How hot one tongue is at `x` (-1 to 1 across) and `y` (0 at the root, 1 at
// the tip), `t` seconds in; 0 or less is outside it. `gone` (0 to 1) burns it
// out. `y` comes back measured from the rounded root.
float flame_heat(float x, inout float y, float seed, float t, float gone) {
	float side = abs(x);
	// A rounded root, higher at its sides than in the middle.
	y -= 0.13 * x * x + 0.05 * noise(vec2(x * 5.0 + seed * 11.0, t * 2.0));
	if (y < 0.0) {
		return -1.0;
	}
	// The tip whips more than the root.
	x += (noise(vec2(seed * 7.0, y * 1.9 - t * 2.4)) - 0.5) * 1.3 * y;
	// Coarse curls, then finer and faster ones that shred the edge.
	float n = 0.52 * noise(vec2(x * 2.2 + seed * 13.0, y * 2.4 - t * 3.0))
			+ 0.30 * noise(vec2(x * 4.8 - seed * 5.0, y * 4.6 - t * 5.2))
			+ 0.18 * noise(vec2(x * 10.0 + seed * 3.0, y * 8.5 - t * 8.0));
	// A tall lick between two short ones, all from one broad root.
	float body = -1.0;
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float beat = noise(vec2(seed * 3.0 + f * 5.0, t * 1.7));
		float top = (k == 0 ? 0.86 : 0.42) + 0.24 * beat;
		float at = k == 0 ? 0.0 : (f * 2.0 - 3.0) * (0.38 + 0.1 * y);
		float wide = k == 0 ? 0.66 : 0.40;
		body = max(body, wide * pow(max(1.0 - y / top, 0.0), 0.8) - abs(x - at));
	}
	float heat = body - (n - 0.40) * (0.30 + 0.75 * y) - gone * (0.10 + 0.6 * n) - (0.06 + 0.4 * gone) * smoothstep(0.30, 0.0, y);
	// Nothing is left hanging in the air once it has burned out.
	heat -= 0.7 * pow(gone, 5.0);
	// Nothing reaches the sides of its quad.
	return heat - 0.5 * smoothstep(0.8, 1.0, side);
}

// Premultiplied color and cover for that heat: it cools from the heart
// outward, and toward the tips.
vec4 flame_color(float heat, float y, float gone, vec3 deep, vec3 mid, vec3 hot) {
	float warm = heat * (1.12 - 0.45 * y) * (1.0 - 0.35 * gone);
	vec3 col = mix(deep * 0.9, mid * 1.35, smoothstep(0.02, 0.24, warm));
	col = mix(col, hot * 2.2, smoothstep(0.20, 0.52, warm));
	// The root melts into the glow under it instead of ending in a cut line.
	float thick = smoothstep(0.0, 0.20, heat) * smoothstep(0.0, 0.16, y) * (1.0 - 0.5 * gone * gone);
	// Covering enough to hold its color on a bright map, light enough to glow.
	return vec4(col * thick, thick * mix(0.45, 0.85, smoothstep(0.05, 0.35, warm)));
}
