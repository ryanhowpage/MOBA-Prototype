shader_type canvas_item;
// Dragonworks: three claw slashes cut across two corners of the screen, one
// after another, and embers drift up from the bottom.

#include "kill_frame.gdshaderinc"

const vec3 DEEP = vec3(0.66, 0.36, 0.08);
const vec3 FIRE = vec3(1.0, 0.62, 0.20);
const vec3 HEART = vec3(1.0, 0.92, 0.66);

// Three slashes across the corner `at` (x and y from the corner inward, both
// growing toward the middle). Returns the cut's glow and its burning heart.
vec2 claws(vec2 at, float start) {
	// `along` runs down the slash, `off` across the three of them.
	vec2 way = normalize(vec2(0.62, -0.78));
	vec2 cross_way = vec2(-way.y, way.x);
	float along = dot(at - vec2(0.02, 0.66), way);
	float off = dot(at - vec2(0.02, 0.66), cross_way) + 0.10 * along * along;
	vec2 sum = vec2(0.0);
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float long = 0.86 - 0.12 * abs(n - 1.0);
		float from = 0.05 * abs(n - 1.0);
		float u = (along - from) / long;
		// The claw takes a tenth of a second to rake through.
		float run = clamp((t - start - 0.03 * n) / 0.11, 0.0, 1.0);
		if (u <= 0.0 || u >= run) {
			continue;
		}
		float wide = 0.021 * pow(4.0 * u * (1.0 - u), 0.6) * (1.0 - 0.35 * smoothstep(0.3, 1.0, t));
		float ragged = 0.006 * (noise(vec2(along * 34.0, n * 7.0)) - 0.5);
		float d = abs(off - 0.12 * n + ragged);
		float heart = smoothstep(wide, wide * 0.45, d);
		float glow = exp(-max(d - wide, 0.0) * 34.0) * smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.85, u);
		sum = max(sum, vec2(glow, heart));
	}
	return sum;
}

// One layer of embers rising from the bottom edge.
float embers(vec2 p, float cells, float seed) {
	p.x += 0.05 * sin(p.y * 5.0 + seed * 9.0 + t * 3.0);
	p.y += t * (0.55 + 0.2 * seed);
	vec2 id = floor(p * cells);
	vec2 at = fract(p * cells) - 0.5;
	at -= 0.32 * vec2(hash(id + seed) - 0.5, hash(id.yx + seed + 3.0) - 0.5) * 2.0;
	float on = step(0.72, hash(id + seed * 5.0));
	return on * smoothstep(0.17, 0.02, length(at * vec2(1.0, 0.7))) * (0.6 + 0.4 * hash(id + 8.0));
}

void fragment() {
	vec2 p = spot(UV);
	// The top left corner, then the bottom right one.
	vec2 a = claws(vec2(p.x + aspect, p.y + 1.0), 0.0);
	vec2 b = claws(vec2(aspect - p.x, 1.0 - p.y), 0.12);
	vec2 cut = max(a, b);

	float low = smoothstep(0.45, 1.0, p.y);
	float bits = max(embers(p, 9.0, 0.3), max(embers(p, 14.0, 0.7), 0.8 * embers(p, 21.0, 1.1))) * smoothstep(0.35, 0.8, p.y);
	float heat = low * (0.30 + 0.25 * noise(vec2(p.x * 2.5, p.y * 3.0 + t * 2.5)));

	vec3 col = mix(DEEP, FIRE, clamp(max(cut.x, bits), 0.0, 1.0));
	col = mix(col, HEART, clamp(max(cut.y, bits * bits), 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(cut.x * 0.75, cut.y), max(bits, heat)), UV));
}
