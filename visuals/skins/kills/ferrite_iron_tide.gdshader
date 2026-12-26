shader_type canvas_item;
// Iron Tide: black iron spikes grow in from every edge in a wave and lie down
// again.

#include "kill_frame.gdshaderinc"

const vec3 BLACK = vec3(0.045, 0.055, 0.070);
const vec3 IRON = vec3(0.22, 0.26, 0.31);
const vec3 SILVER = vec3(0.84, 0.91, 0.96);

// One row of spikes on a straight edge. `along` runs down the edge, `deep` in
// from it. Returns how much is iron and how close it is to a needle's lit side.
vec2 row(float along, float deep, float cells, float seed, float tall) {
	vec2 sum = vec2(0.0);
	float u = along * cells + seed * 3.7;
	for (int k = -1; k <= 1; k++) {
		float id = floor(u) + float(k);
		float odd = hash(vec2(id, seed));
		// The wave comes round the frame, so they don't all stand at once.
		float start = 0.14 * (0.5 + 0.5 * sin(id * 0.45 + seed)) + 0.06 * odd;
		float grown = smoothstep(start, start + 0.16, t) * (1.0 - smoothstep(0.58 + start, 0.80 + start, t));
		float high = tall * (0.55 + 0.75 * odd) * grown;
		if (high < 0.01) {
			continue;
		}
		float v = clamp(deep / high, 0.0, 1.0);
		float lean = (hash(vec2(id, seed + 4.0)) - 0.5) * 0.9;
		float x = u - id - 0.5 - lean * v * v;
		// Broad at the foot and drawn out to a needle, like iron on a magnet.
		float wide = 0.62 * (1.0 - v) * (1.0 - v) + 0.045 * (1.0 - v);
		float body = smoothstep(wide, wide - 0.06, abs(x)) * step(deep, high);
		float lit = body * smoothstep(-0.10, 0.9, x / max(wide, 0.02)) * smoothstep(0.05, 0.8, v);
		sum = max(sum, vec2(body, lit));
	}
	return sum;
}

void fragment() {
	vec2 p = spot(UV);
	vec2 far = vec2(aspect, 1.0) - abs(p);
	vec2 a = max(row(p.x, far.y, 7.0, sign(p.y) + 2.0, 0.30), row(p.x, far.y, 12.0, sign(p.y) + 6.0, 0.17));
	vec2 b = max(row(p.y, far.x, 7.0, sign(p.x) + 11.0, 0.34), row(p.y, far.x, 12.0, sign(p.x) + 15.0, 0.19));
	vec2 all = max(a, b);
	vec3 col = mix(BLACK, IRON, clamp(all.y * 1.4, 0.0, 1.0));
	col = mix(col, SILVER, smoothstep(0.55, 1.0, all.y));
	// Loose filings blown off the tips.
	vec2 cell = p * 26.0 + vec2(t * 9.0, sin(p.x * 3.0) * 2.0);
	float grit = step(0.93, hash(floor(cell))) * smoothstep(0.35, 0.1, length(fract(cell) - 0.5));
	col = mix(col, SILVER * 0.7, grit * (1.0 - all.x));
	COLOR = vec4(col, frame(max(all.x, grit * 0.5), UV));
}
