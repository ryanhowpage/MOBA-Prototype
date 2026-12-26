shader_type canvas_item;
// Wish's kill: a shooting star runs once round the edges of the screen and
// leaves a silver trail (ui/kill_flash.gd).
render_mode unshaded;

#include "res://visuals/skins/kills/kill_frame.gdshaderinc"

const vec3 DUSK = vec3(0.24, 0.20, 0.55);
const vec3 SILVER = vec3(0.78, 0.85, 1.0);
const vec3 GOLD = vec3(1.0, 0.90, 0.62);

float star(vec2 p, float turn) {
	float r = length(p);
	float a = atan(p.x, -p.y) + turn;
	float w = 6.2831853 / 5.0;
	float b = abs(mod(a + w * 0.5, w) - w * 0.5);
	vec2 q = vec2(sin(b), cos(b)) * r;
	return dot(q - vec2(0.0, 1.0), normalize(vec2(0.62, 0.225)));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 q = vec2(p.x / aspect, p.y);
	// The track follows the screen's own shape, a little in from the edge.
	float out_ = pow(pow(abs(q.x), 6.0) + pow(abs(q.y), 6.0), 1.0 / 6.0);
	const float TRACK = 0.885;
	// 0..1 once round, clockwise from the top left.
	float turn = fract(atan(q.x, -q.y) / 6.2831853 + 0.12);
	float run = smoothstep(0.0, 1.0, clamp(t / 0.62, 0.0, 1.0));
	float head = run * 1.02;
	float behind = head - turn;
	float lit = smoothstep(0.0, 0.012, behind) * smoothstep(0.0, 0.05, turn) * (1.0 - smoothstep(0.96, 1.0, turn));
	float off = (out_ - TRACK);

	float fresh = exp(-max(behind, 0.0) * 5.0);
	float line = exp(-abs(off) * mix(70.0, 22.0, fresh)) * lit;
	float veil = exp(-abs(off) * 9.0) * lit * (0.22 + 0.45 * fresh);
	// Glitter that falls out of the trail and drifts inward and out.
	vec2 g = vec2(turn * 90.0, off * 26.0 + t * 1.5);
	vec2 cell = floor(g);
	vec2 s = fract(g) - 0.5 - (vec2(hash(cell), hash(cell + 5.0)) - 0.5) * 0.6;
	float spark = (1.0 - smoothstep(0.05, 0.28, abs(s.x) + abs(s.y))) * step(0.45, hash(cell + 2.0)) * lit * exp(-abs(off) * 11.0);
	spark *= 0.55 + 0.45 * sin(t * 9.0 + hash(cell) * 6.28);

	// The star itself.
	float way = (head - 0.12) * 6.2831853;
	vec2 dir = vec2(sin(way), -cos(way));
	float reach = TRACK / pow(pow(abs(dir.x), 6.0) + pow(abs(dir.y), 6.0), 1.0 / 6.0);
	vec2 at = dir * reach * vec2(aspect, 1.0);
	vec2 b = (p - at) / 0.105;
	float body = (1.0 - smoothstep(0.0, 0.05, star(b, t * 9.0))) * step(run, 0.999);
	float halo = exp(-length(b) * 0.95) * (1.0 - smoothstep(0.60, 0.72, t));

	float a = max(max(line, veil), max(spark, halo));
	vec3 col = mix(DUSK, SILVER, clamp(line * 1.3 + veil + spark, 0.0, 1.0));
	col = mix(col, GOLD, clamp(halo + fresh * line * 0.5, 0.0, 1.0));
	col = mix(col, vec3(1.0, 0.98, 0.92), max(body, spark * 0.6));
	COLOR.rgb = col;
	COLOR.a = frame(max(a, body), UV);
}
