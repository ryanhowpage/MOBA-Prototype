shader_type canvas_item;
// Four Seasons: a branch along the top and down both sides blossoms, its
// blossoms turn to amber leaves, and the leaves come down.

#include "kill_frame.gdshaderinc"

const vec3 BARK = vec3(0.34, 0.21, 0.12);
const vec3 BARK_LIT = vec3(0.66, 0.46, 0.26);
const vec3 PETAL = vec3(1.0, 0.72, 0.93);
const vec3 HEART = vec3(1.0, 0.92, 0.55);
const vec3 TURNED = vec3(0.94, 0.58, 0.12);
const vec3 GOLD = vec3(1.0, 0.80, 0.30);

// The branch: from the top middle out to the corner and down the side.
vec2 limb(float u, float s) {
	vec2 a = vec2(0.10, -1.02);
	vec2 b = vec2(aspect * 1.02, -0.98);
	vec2 c = vec2(aspect * 0.99, 0.62);
	vec2 at = mix(mix(a, b, u), mix(b, c, u), u);
	at.y += 0.035 * sin(u * 14.0 + s);
	at.x += 0.025 * sin(u * 11.0 + 2.0 * s);
	return at;
}

void fragment() {
	vec2 p = spot(UV);
	float s = p.x < 0.0 ? 1.0 : 0.0;
	vec2 q = vec2(abs(p.x), p.y);
	float grown = smoothstep(0.0, 0.16, t);
	float turned = smoothstep(0.26, 0.42, t);

	float wood = 0.0;
	float lit = 0.0;
	vec2 last = limb(0.0, s);
	for (int i = 1; i <= 14; i++) {
		float u = float(i) / 14.0;
		vec2 next = limb(u, s);
		vec2 way = next - last;
		float along = clamp(dot(q - last, way) / dot(way, way), 0.0, 1.0);
		float d = distance(q, last + way * along);
		float wide = mix(0.040, 0.012, u);
		float on = smoothstep(wide, wide * 0.75, d) * step(u, grown + 0.02);
		wood = max(wood, on);
		lit = max(lit, on * smoothstep(0.0, wide, last.y + way.y * along - q.y + 0.4 * wide));
		last = next;
	}
	vec3 col = mix(BARK, BARK_LIT, lit);
	float alpha = wood * 0.9;

	for (int i = 0; i < 26; i++) {
		float n = float(i);
		float h = hash(vec2(n, 3.0 + s));
		float k = hash(vec2(n, 9.0 + s));
		float u = (n + 0.5) / 26.0;
		vec2 at = limb(u, s) + 0.20 * (vec2(h, k) - vec2(0.75, 0.25));
		// All of them let go, one just after another.
		float fall = max(0.0, t - 0.44 - 0.14 * h) / 0.4;
		at += vec2(-0.05 * sin(fall * 5.0 + n), 1.5 * fall * (0.35 + fall));
		vec2 f = q - at;
		float turn = n * 2.4 + fall * (3.0 + 2.0 * k);
		f = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * f;
		float size = 0.075 * (0.8 + 0.5 * k) * smoothstep(0.02, 0.12, t - 0.12 * u);
		float a = atan(f.y, f.x);
		float d = length(f);
		float bloom = 0.62 + 0.38 * abs(cos(a * 2.5));
		float leaf = 0.40 + 0.60 * pow(abs(cos(a * 2.5)), 2.5);
		float shape = size * mix(bloom, leaf, turned);
		float on = smoothstep(shape, shape - 0.010, d) * step(0.002, size);
		vec3 face = mix(mix(PETAL, vec3(1.0), smoothstep(size * 0.9, size * 0.3, d)), mix(TURNED, GOLD, k), turned);
		face = mix(face, HEART, smoothstep(0.018, 0.010, d) * (1.0 - 0.5 * turned));
		face *= mix(1.0, 0.86, smoothstep(shape - 0.022, shape - 0.006, d));
		col = mix(col, face, on);
		alpha = max(alpha, on * 0.95);
	}
	COLOR = vec4(col, frame(alpha, UV));
}
