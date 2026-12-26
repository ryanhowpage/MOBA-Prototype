shader_type canvas_item;
// Galaxy Eater's kill effect: the stars at the edges of the screen stretch,
// slide toward the corners and go down small dark mouths there.
#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

void fragment() {
	vec2 p = spot(UV);
	vec2 corner = vec2(aspect, 1.0) * 0.93 * sign(p + 0.00001);
	vec2 d = p - corner;
	float r = length(d);
	float a = atan(d.y, d.x);
	float pull = t * t * (3.0 - 2.0 * t);
	// Wind the picture round the corner and draw it in.
	float turn = a + (0.35 + 1.1 * pull) / max(r + 0.15, 0.15);
	float deep = log(max(r, 0.02)) + 1.5 * pull;
	vec3 col = mix(vec3(0.07, 0.03, 0.10), vec3(0.42, 0.13, 0.34), noise(vec2(turn * 2.0, deep * 2.5)));
	float arm = pow(max(0.5 + 0.5 * cos(3.0 * turn + 2.0 * deep), 0.0001), 3.0);
	col += vec3(0.95, 0.60, 0.24) * arm * 0.55 * smoothstep(1.3, 0.2, r);
	float shine = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float ways = 30.0 + 13.0 * k;
		vec2 g = vec2(turn / 6.2831853 * ways, deep * (3.2 + k));
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5;
		cell.x = mod(cell.x, ways);
		f -= (vec2(hash(cell + k), hash(cell + k + 5.0)) - 0.5) * 0.5;
		// Long and thin along the way they fall, longer as time goes on.
		f *= vec2(1.0 + 1.2 * pull, 1.0 / (1.0 + 2.6 * pull));
		shine += smoothstep(0.17, 0.0, length(f)) * step(0.52, hash(cell + k + 11.0));
	}
	col += mix(vec3(1.0, 0.86, 0.60), vec3(1.0, 0.70, 0.88), noise(p * 5.0)) * min(shine, 1.0);
	// The mouths, with a thin bright rim.
	float mouth = 0.07 + 0.09 * pull;
	col = mix(vec3(0.0), col, smoothstep(mouth - 0.01, mouth + 0.01, r));
	float rim = exp(-pow(abs(r - mouth - 0.012) / 0.010, 2.0));
	col += vec3(1.0, 0.82, 0.48) * rim;
	// Halfway between two corners the pull is even, so the picture thins out
	// there and no seam shows.
	vec2 q = abs(UV * 2.0 - 1.0);
	float ease = smoothstep(0.0, 0.34, min(q.x, q.y));
	col = mix(vec3(0.16, 0.06, 0.16), col, ease);
	COLOR = vec4(col, frame(0.50 + 0.35 * ease * min(shine + arm * 0.5 + rim, 1.0) + 0.3 * step(r, mouth), UV));
}
