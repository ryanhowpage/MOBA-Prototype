shader_type canvas_item;
// Oathkeeper: lines of glowing writing run round the edges. It is the oath on
// her armor, in plain English capitals: I WILL STAND HERE UNTIL THE LAST OF
// THEM IS HOME.

#include "kill_frame.gdshaderinc"

const vec3 GOLD = vec3(0.92, 0.62, 0.18);
const vec3 BRIGHT = vec3(1.0, 0.92, 0.70);
const int COUNT = 50;
// One letter each: 5 by 5 dots, the lowest bit at the top left.
const int[] OATH = {
	14815374, 0, 18732593, 14815374, 15762465, 15762465, 0, 16267326, 4329631, 18415150,
	18667121, 16303663, 0, 18415153, 32554047, 18136623, 32554047, 0, 15255089, 18667121,
	4329631, 14815374, 15762465, 0, 4329631, 18415153, 32554047, 0, 15762465, 18415150,
	16267326, 4329631, 0, 15255086, 1096767, 0, 4329631, 18415153, 32554047, 18405233,
	0, 14815374, 16267326, 0, 18415153, 15255086, 18405233, 32554047, 0, 0
};

// A line of the oath: `u` letters along it, `v` 0 at the top and 1 at the foot.
float script(float u, float v) {
	int letter = OATH[int(mod(floor(u), float(COUNT)))];
	vec2 at = vec2(fract(u) * 6.4, v * 5.0);
	ivec2 dot_ = ivec2(floor(at));
	if (dot_.x > 4 || dot_.y < 0 || dot_.y > 4) {
		return 0.0;
	}
	return float((letter >> (dot_.y * 5 + dot_.x)) & 1);
}

void fragment() {
	vec2 p = spot(UV);
	vec2 in_ = vec2(aspect, 1.0) - abs(p);
	// Above and below it runs from corner to corner, at the sides between them.
	bool flat_ = in_.y < 0.33;
	float d = flat_ ? in_.y : in_.x;
	// How far round the frame this point is, clockwise from the top left.
	float whole = 4.0 * (aspect + 1.0);
	float u;
	if (flat_) {
		u = p.y < 0.0 ? p.x + aspect : 3.0 * aspect + 2.0 - p.x;
	} else {
		u = p.x > 0.0 ? 2.0 * aspect + p.y + 1.0 : 4.0 * aspect + 3.0 - p.y;
	}
	// It reads left to right above and below, and downward at the sides.
	float along = flat_ ? p.x + aspect : p.y + 1.0;
	bool inward = flat_ ? p.y > 0.0 : p.x < 0.0;
	float ink = 0.0;
	float pen = 0.0;
	for (int i = 0; i < 3; i++) {
		float n = float(i);
		float v = (d - 0.034 - 0.098 * n) / 0.062;
		if (v < 0.0 || v > 1.0) {
			continue;
		}
		// Two pens start at opposite corners and write toward each other.
		float half_ = mod((i % 2 == 0 ? u : whole - u) + 0.9 * n, whole * 0.5);
		float run = whole * 0.5 * smoothstep(0.02 * n, 0.42 + 0.05 * n, t);
		float letters = script(along / 0.078 + 17.0 * n + (flat_ ? 0.0 : 23.0), inward ? 1.0 - v : v);
		ink = max(ink, letters * step(half_, run));
		pen = max(pen, exp(-abs(half_ - run) * 16.0) * step(t, 0.55));
	}
	float haze = 0.16 * smoothstep(0.40, 0.0, min(in_.x, in_.y));
	vec3 col = mix(GOLD, BRIGHT, clamp(ink + pen, 0.0, 1.0));
	COLOR = vec4(col, frame(max(ink, max(pen * 0.7, haze)), UV));
}
