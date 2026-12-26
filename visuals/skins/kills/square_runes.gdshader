shader_type canvas_item;
// Hammer Of Stars' kill effect: square runes stand all round the edges of the
// screen and light up one by one, each struck with a few sparks. The signs are
// made up; they are the ones on the hammer.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"
#include "engines_ring.gdshaderinc"

const vec3 STEEL = vec3(0.20, 0.215, 0.25);
const vec3 GOLD = vec3(1.0, 0.80, 0.34);
const vec3 WHITE = vec3(1.0, 0.98, 0.88);
const float LIE = 0.135;
const float CORNER = 0.16;

float bar(vec2 p, vec2 a, vec2 b) {
	vec2 lo = min(a, b) - 0.17;
	vec2 hi = max(a, b) + 0.17;
	vec2 d = max(lo - p, p - hi);
	return max(d.x, d.y);
}

// Distance to sign `k` on a grid that runs -1..1 both ways. All are closed and
// even on both sides.
float sign_(vec2 p, int k) {
	if (k == 0) {
		return min(min(min(bar(p, vec2(-1.0, -1.0), vec2(-1.0, 1.0)),
				bar(p, vec2(-1.0, 1.0), vec2(1.0, 1.0))),
				bar(p, vec2(1.0, 1.0), vec2(1.0, -1.0))),
				bar(p, vec2(0.0, -1.0), vec2(0.0, 0.0)));
	}
	if (k == 1) {
		return min(min(min(min(bar(p, vec2(-1.0, -1.0), vec2(-1.0, 1.0)),
				bar(p, vec2(-1.0, 1.0), vec2(1.0, 1.0))),
				bar(p, vec2(1.0, 1.0), vec2(1.0, -1.0))),
				bar(p, vec2(1.0, -1.0), vec2(-1.0, -1.0))),
				bar(p, vec2(0.0, 0.0), vec2(0.0, 0.0)));
	}
	if (k == 2) {
		return min(min(min(min(bar(p, vec2(-1.0, 0.0), vec2(-1.0, 1.0)),
				bar(p, vec2(-1.0, 1.0), vec2(1.0, 1.0))),
				bar(p, vec2(1.0, 1.0), vec2(1.0, 0.0))),
				bar(p, vec2(1.0, 0.0), vec2(-1.0, 0.0))),
				bar(p, vec2(0.0, 0.0), vec2(0.0, -1.0)));
	}
	if (k == 3) {
		return min(min(min(bar(p, vec2(-1.0, 1.0), vec2(-1.0, -1.0)),
				bar(p, vec2(-1.0, -1.0), vec2(1.0, -1.0))),
				bar(p, vec2(1.0, -1.0), vec2(1.0, 1.0))),
				bar(p, vec2(0.0, 1.0), vec2(0.0, 0.0)));
	}
	return min(min(min(min(bar(p, vec2(-1.0, -1.0), vec2(-1.0, 0.0)),
			bar(p, vec2(-1.0, 0.0), vec2(1.0, 0.0))),
			bar(p, vec2(1.0, 0.0), vec2(1.0, -1.0))),
			bar(p, vec2(1.0, -1.0), vec2(-1.0, -1.0))),
			bar(p, vec2(0.0, 0.0), vec2(0.0, 1.0)));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 road = ring_road(p, LIE, CORNER);
	float len = ring_length(LIE, CORNER);
	float n = floor(len / 0.235);
	float slot = floor(road.y * n);
	vec2 g = vec2((fract(road.y * n) - 0.5) * len / n, road.x) / 0.062;
	float d = sign_(g, int(mod(slot * 3.0 + floor(slot / 5.0), 5.0))) * 0.062;
	float mark = 1.0 - smoothstep(-0.002, 0.003, d);
	// Struck in turn, once round.
	float when = 0.03 + 0.55 * slot / n;
	float since = t - when;
	float lit = smoothstep(0.0, 0.02, since);
	float fresh = lit * exp(-max(since, 0.0) * 14.0);
	float edge_line = 1.0 - smoothstep(0.003, 0.007, abs(abs(road.x) - 0.108));
	float band = 1.0 - smoothstep(0.108, 0.113, abs(road.x));
	float glow = exp(-max(d, 0.0) * 34.0) * lit;
	// Sparks flying in off the blow.
	vec2 s = vec2(g.x, g.y) * 0.062;
	float way = atan(s.x, -s.y);
	float ray = pow(max(cos(way * 9.0 + slot * 2.0), 0.0), 18.0);
	float out_ = length(s);
	float spark = ray * exp(-pow((out_ - 0.06 - max(since, 0.0) * 1.6) * 26.0, 2.0)) * fresh * 1.6;
	vec3 col = STEEL * band * (0.45 + 0.25 * noise(vec2(road.y * len * 9.0, road.x * 60.0)));
	col = mix(col, STEEL * 0.35, mark * (1.0 - lit) * band);
	col += GOLD * (mark * lit * 0.9 + glow * 0.45 + edge_line * (0.18 + 0.5 * lit)) + WHITE * (mark * (0.15 * lit + 0.6 * fresh) + spark);
	float shown = frame(0.85, UV);
	COLOR = vec4(min(col, vec3(1.0)) * min(shown * 1.1, 1.0), frame(max(band * 0.95, max(glow * 0.3, 0.45 * smoothstep(0.0, 0.1, road.x))), UV));
}
