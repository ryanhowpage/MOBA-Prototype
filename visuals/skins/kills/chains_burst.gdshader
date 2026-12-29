shader_type canvas_item;
// Titan Unchained: chains pull tight along the edges of the screen, glow at
// every link, and burst.

#include "kill_frame.gdshaderinc"

const vec3 IRON = vec3(0.36, 0.27, 0.18);
const vec3 BRONZE = vec3(1.0, 0.66, 0.26);
const vec3 HEART = vec3(1.0, 0.94, 0.74);

// When the chains let go.
const float SNAP = 0.40;

// One chain along x at the height `y`: links face on and edge on in turn.
// Returns how much link is here and how hot it is.
vec2 chain(float x, float y, float size, float seed) {
	float k = x / size;
	float n = floor(k);
	// After the snap each link flies off on its own.
	float gone = max(t - SNAP, 0.0);
	float throw_ = hash(vec2(n, seed));
	y += gone * (throw_ - 0.35) * 1.7;
	float turn = gone * (throw_ - 0.5) * 16.0;
	vec2 q = vec2((fract(k) - 0.5) * size, y);
	q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q;
	bool flat_ = mod(n, 2.0) < 0.5;
	vec2 b = vec2(size * 0.62, size * (flat_ ? 0.34 : 0.10));
	float d = length(vec2(max(abs(q.x) - b.x + b.y, 0.0), q.y)) - b.y;
	float body = flat_ ? smoothstep(0.012, 0.004, abs(d + size * 0.09) - size * 0.09) : smoothstep(0.008, 0.0, d);
	float shine = 0.35 + 0.65 * smoothstep(0.1 * size, -0.25 * size, q.y);
	return vec2(body, shine);
}

void fragment() {
	vec2 p = spot(UV);
	float pull = smoothstep(0.0, 0.16, t);
	// Slack at first, then straight and trembling.
	float slack = 0.20 * (1.0 - pull);
	float shake = 0.008 * sin(t * 160.0) * pull * step(t, SNAP);
	float heat = smoothstep(0.10, SNAP, t) * (1.0 - 0.6 * smoothstep(SNAP, 1.0, t));
	vec2 best = vec2(0.0);
	float sx = p.x / aspect;
	float drift = (1.0 - pull) * 0.5;
	best = max(best, chain(p.x + drift, p.y + 0.90 - slack * (1.0 - sx * sx) + shake, 0.17, 1.0));
	best = max(best, chain(p.x - drift + 0.08, p.y - 0.90 + slack * (1.0 - sx * sx) - shake, 0.17, 2.0));
	best = max(best, chain(p.y + drift, p.x + aspect - 0.11 - slack * (1.0 - p.y * p.y) + shake, 0.17, 3.0));
	best = max(best, chain(p.y - drift + 0.05, p.x - aspect + 0.11 + slack * (1.0 - p.y * p.y) - shake, 0.17, 4.0));

	// Sparks thrown inward from the corners when they burst.
	float after = max(t - SNAP, 0.0);
	vec2 cell = p * 11.0 + vec2(0.0, after * after * 9.0);
	vec2 at = fract(cell) - 0.5 - 0.3 * vec2(hash(floor(cell)) - 0.5, hash(floor(cell).yx + 4.0) - 0.5);
	float sparks = step(0.80, hash(floor(cell) + 9.0)) * smoothstep(0.14, 0.0, length(at)) * smoothstep(0.0, 0.05, after);
	float glow = 0.22 * heat * edge(UV);

	vec3 col = mix(IRON, BRONZE, clamp(best.y * 0.4 + heat * 0.8, 0.0, 1.0));
	col = mix(col, HEART, clamp(heat * best.y * 0.7 * best.x + sparks, 0.0, 1.0));
	col = mix(BRONZE, col, clamp(best.x + sparks, 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(best.x, sparks), glow), UV));
}
