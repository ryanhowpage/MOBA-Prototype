shader_type canvas_item;
// Chain Reaction's kill effect: bright scrap streaks past round the edges of
// the screen, faster and faster, each piece with a thin trail.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

void fragment() {
	vec2 p = spot(UV);
	vec2 q = UV * 2.0 - 1.0;
	float e = edge(UV);
	float a = atan(q.y, q.x) / 6.2831853;
	// How far in from the screen's own edge, so lanes follow its shape.
	float far = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	vec3 col = mix(vec3(0.05, 0.08, 0.14), vec3(0.26, 0.17, 0.08), noise(p * 2.5));
	float a_all = 0.30;
	for (int i = 0; i < 7; i++) {
		float k = float(i);
		float lane = 0.70 + 0.052 * k;
		// It speeds up: the way gone grows with the square of the time.
		float gone = (0.25 * t + 0.85 * t * t) * (0.7 + 0.12 * k);
		float n = 7.0 + mod(k * 3.0, 5.0);
		float s = (a - gone) * n + hash(vec2(k, 3.0));
		float who = floor(s);
		float f = fract(s);
		float here = step(0.42, hash(vec2(mod(who, n), k)));
		float wob = (hash(vec2(mod(who, n), k + 9.0)) - 0.5) * 0.03;
		float d = abs(far - lane - wob);
		// A jagged chip in front, its trail behind.
		float chip = step(d, 0.013 + 0.007 * hash(vec2(who, k + 2.0)) - 0.12 * abs(f - 0.88)) * here;
		float trail = smoothstep(0.88 - 0.35 - 0.45 * t, 0.88, f) * step(f, 0.90) * exp(-d * d * 14000.0) * here;
		vec3 paint = mix(vec3(1.0, 0.76, 0.30), mix(vec3(0.50, 0.86, 0.95), vec3(0.98, 0.95, 0.88), step(0.7, hash(vec2(who, k + 5.0)))), step(0.5, hash(vec2(who, k + 4.0))));
		col = mix(col, paint, max(chip, trail * 0.8));
		a_all = max(a_all, max(chip, trail * 0.85));
	}
	COLOR = vec4(col, frame(a_all * 0.85, UV));
}
