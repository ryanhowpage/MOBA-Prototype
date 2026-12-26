shader_type canvas_item;
// Still Point's kill effect: thin orbit rings settle round the edges of the
// screen, and the planets on them glide more and more slowly and stop.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float far = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	// The same length both ways, for round planets.
	vec2 p = spot(UV);
	float still = 1.0 - pow(1.0 - min(t / 0.6, 1.0), 3.0);
	vec3 col = mix(vec3(0.035, 0.045, 0.12), vec3(0.10, 0.10, 0.24), noise(p * 2.0));
	float alpha = 0.42;
	// Small stars that never move at all.
	vec2 cell = floor(p * 11.0);
	vec2 in_cell = fract(p * 11.0) - 0.5;
	float star = smoothstep(0.10, 0.0, length(in_cell - (vec2(hash(cell), hash(cell + 3.0)) - 0.5) * 0.7)) * step(0.7, hash(cell + 7.0));
	col += vec3(1.0, 0.95, 0.85) * star * 0.8;
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float lane = 0.74 + 0.075 * k + 0.05 * (1.0 - still) * (k - 1.5);
		float ring = 1.0 - smoothstep(0.0015, 0.005, abs(far - lane));
		col = mix(col, vec3(1.0, 0.88, 0.62), ring * 0.8);
		alpha = max(alpha, ring * 0.8);
		for (int j = 0; j < 2; j++) {
			float a = 0.9 + 1.9 * k + 3.1416 * float(j) - 0.85 * (1.0 - still) * (1.0 + 0.3 * k);
			vec2 way = vec2(cos(a), sin(a));
			vec2 at = way * lane / pow(pow(abs(way.x), 4.0) + pow(abs(way.y), 4.0), 0.25) * vec2(aspect, 1.0);
			float size = 0.036 + 0.014 * hash(vec2(k, float(j)));
			vec2 d = (p - at) / size;
			float r = length(d);
			float ball = 1.0 - smoothstep(0.92, 1.0, r);
			float pick = hash(vec2(k + 3.0, float(j)));
			vec3 body = pick < 0.33 ? vec3(0.90, 0.64, 0.38) : (pick < 0.66 ? vec3(0.46, 0.70, 0.95) : vec3(0.70, 0.58, 0.95));
			body = mix(body, vec3(1.0, 0.95, 0.82), 0.45 * step(0.25, abs(sin(d.y * 4.0 + pick * 6.0))));
			body *= 0.45 + 0.65 * clamp(0.6 - 0.5 * (d.x + d.y), 0.0, 1.0);
			col = mix(col, body, ball);
			alpha = max(alpha, ball);
		}
	}
	COLOR = vec4(col, frame(alpha * 0.85, UV));
}
