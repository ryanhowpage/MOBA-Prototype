shader_type spatial;
// Broken Idol: the deck torn open like a sheet of paper, with the night sky
// under it (visuals/fx_kits/skins/null_broken_idol.gd). It lies on the floor,
// runs `long` meters along +Z and `half_angle` to each side of it, and never
// reaches past either. An angle of PI is a round hole.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float half_angle = 0.4;
uniform float long = 5.0;
uniform float life = 0.7;
// Half the width of the strip down the middle that bites deepest, or 0.
uniform float band = 0.0;
uniform float age = 0.0;

varying vec2 at;
varying vec3 seen;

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

// Small round stars, `n` to the meter.
float stars(vec2 p, float n, float some) {
	vec2 cell = floor(p * n);
	vec2 f = fract(p * n) - 0.5;
	vec2 off = (vec2(hash(cell), hash(cell + 7.0)) - 0.5) * 0.6;
	float d = length(f - off);
	return smoothstep(0.13, 0.02, d) * step(some, hash(cell + 3.0)) * (0.55 + 0.45 * sin(TIME * 4.0 + hash(cell) * 40.0));
}

void vertex() {
	at = VERTEX.xz;
	seen = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	float r = length(at);
	float a = abs(atan(at.x, at.y));
	float k = clamp(age / life, 0.0, 1.0);
	// Rips from the near end outward, holds, then seals from both sides.
	float run = smoothstep(0.0, 0.22, k);
	float wide = (1.0 - pow(1.0 - clamp(k / 0.26, 0.0, 1.0), 3.0)) * (1.0 - smoothstep(0.62, 1.0, k));
	float round_ = step(3.0, half_angle);
	// Meters from the edge of the tear; below zero is inside it.
	float side = round_ > 0.5 ? r - long * wide : max(sin(min(a, 1.57)) * r - tan(min(half_angle, 1.2)) * r * 0.94 * wide, r - long * run);
	// How much room there is here from the middle of the tear to its edge.
	float room = round_ > 0.5 ? long * wide : tan(min(half_angle, 1.2)) * r * wide;
	float fine = clamp(room * 1.6, 0.0, 1.0);
	float grain = (noise(at * 5.0) - 0.5) * 0.34 + (noise(at * 15.0 + 9.0) - 0.5) * 0.13;
	// Torn only inward, so it never shows more reach than there is.
	float d = side + (0.12 + grain) * fine;
	float open = wide > 0.02 ? smoothstep(0.02, -0.02, d) : 0.0;
	// The paper's own thickness: a white lip, then its shadow on the sky.
	float thick = 0.03 + 0.09 * fine;
	float lip = smoothstep(0.02, -0.01, d) * smoothstep(-thick - 0.02, -thick, d);
	float shade = smoothstep(-0.12 - 0.45 * fine, -0.05, d);
	// The sky lies far below: it slides against the floor as the camera moves.
	vec2 deep = at + normalize(seen).xz * 1.4 + vec2(0.0, TIME * 0.05);
	float cloud = noise(deep * 0.9) * 0.65 + noise(deep * 2.3 + 4.0) * 0.35;
	vec3 sky = mix(vec3(0.004, 0.005, 0.022), vec3(0.075, 0.045, 0.26), smoothstep(0.35, 0.8, cloud));
	sky += vec3(0.02, 0.15, 0.23) * smoothstep(0.42, 0.85, noise(deep * 1.1 + 21.0) * 0.6 + noise(deep * 2.9 + 3.0) * 0.4);
	sky += vec3(1.0, 1.03, 1.15) * (stars(deep, 3.0, 0.62) * 1.5 + stars(deep + 5.0, 6.5, 0.7) * 0.9);
	float strip = (abs(at.x) - band) / 0.022;
	sky += vec3(0.42, 0.50, 1.0) * (exp(-strip * strip) + 0.12 * step(abs(at.x), band)) * step(0.001, band);
	vec3 paper = vec3(0.93, 0.90, 0.84) * (0.86 + 0.14 * noise(at * 9.0));
	ALBEDO = mix(sky * (1.0 - 0.6 * shade), paper, lip);
	// A little of the light spills onto the floor around it.
	float spill = smoothstep(0.35, 0.0, d) * (1.0 - open) * 0.22 * wide;
	ALBEDO = mix(vec3(0.62, 0.68, 1.0), ALBEDO, open);
	// Keep inside the real edges.
	spill *= smoothstep(0.02, -0.06, r - long) * (round_ > 0.5 ? 1.0 : smoothstep(0.02, -0.04, a - half_angle));
	ALPHA = clamp(open * 0.97 + spill, 0.0, 1.0);
}
