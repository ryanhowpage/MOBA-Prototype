shader_type canvas_item;
// Star Press's kill effect: plates of black and gold press in from the edges
// of the screen, and small diamonds glitter in the corners.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 BLACK = vec3(0.055, 0.05, 0.065);
const vec3 STEEL = vec3(0.20, 0.19, 0.23);
const vec3 GOLD = vec3(0.92, 0.66, 0.22);
const vec3 PALE = vec3(1.0, 0.92, 0.66);
const vec3 ICE = vec3(0.86, 0.95, 0.98);

// One cut stone round `c`, `r` tall: x is how much of it is here, y its light.
vec2 stone(vec2 p, vec2 c, float r, float seed) {
	vec2 q = (p - c) / r;
	// A flat top, wide shoulders and a point.
	float top = max(q.y - 1.0, max(-0.55 - q.y, abs(q.x) * 1.0 - 0.92));
	float cut_ = max(top, abs(q.x) * 1.12 + q.y * 0.92 - 0.92);
	float roof = abs(q.x) * 0.9 - q.y * 0.9 - 1.12;
	float d = max(cut_, roof);
	float body = 1.0 - smoothstep(-0.04, 0.03, d);
	// Facets: each a flat tone of its own that turns over as the light moves.
	float table = step(q.y, -0.16);
	float facet = floor(q.x * mix(2.4, 3.2, table) / max(0.25, mix(1.0 - q.y * 0.8, 1.0, table)) + 10.0) + table * 7.0;
	float lit = 0.5 + 0.5 * sin(facet * 2.4 + seed * 9.0 + t * 9.0);
	float rim = 1.0 - smoothstep(0.0, 0.09, abs(d + 0.05));
	return vec2(body, 0.35 + 0.65 * lit + rim * 0.35);
}

// A four pointed glint.
float glint(vec2 p, vec2 c, float r) {
	vec2 q = abs(p - c) / r;
	return clamp(0.05 / (q.x * q.y * 14.0 + 0.05) * (1.0 - smoothstep(0.2, 1.0, max(q.x, q.y))), 0.0, 1.0);
}

void fragment() {
	vec2 p = spot(UV);
	// Two strokes: the plates slam in, give a little, and draw back at the end.
	float push = smoothstep(0.0, 0.10, t) - 0.10 * smoothstep(0.12, 0.20, t) + 0.10 * smoothstep(0.24, 0.30, t);
	push *= 1.0 - smoothstep(0.72, 1.0, t);
	float side = aspect - abs(p.x);
	float flat_ = 1.0 - abs(p.y);
	// Side plates have a stepped edge, top and bottom ones are plain bars.
	float along = abs(fract(p.y * 2.5 + 0.5) - 0.5) * 2.0;
	float teeth = smoothstep(0.42, 0.58, along);
	float reach_x = push * (0.17 + 0.07 * teeth);
	float reach_y = push * 0.13;
	float in_x = reach_x - side;
	float in_y = reach_y - flat_;
	float inner = max(in_x, in_y);
	float plate = smoothstep(-0.004, 0.004, inner);
	// Brushed black steel, a gold lip on the closing edge and a thin line behind it.
	float brush = noise(vec2(p.x * 3.0, p.y * 90.0)) * step(in_y, in_x) + noise(vec2(p.x * 90.0, p.y * 3.0)) * step(in_x, in_y);
	vec3 col = mix(BLACK, STEEL, 0.25 + 0.5 * brush);
	float lip = 1.0 - smoothstep(0.018, 0.026, inner);
	float line_ = smoothstep(0.045, 0.049, inner) * (1.0 - smoothstep(0.057, 0.061, inner));
	float sheen = 0.55 + 0.45 * sin((p.x + p.y) * 5.0 - t * 12.0);
	col = mix(col, mix(GOLD * 0.75, PALE, sheen * 0.7), max(lip, line_ * 0.8));
	// The light squeezed out where the plates meet the fight.
	float squeeze = exp(-max(-inner, 0.0) * 22.0) * (1.0 - plate) * smoothstep(0.06, 0.12, t) * (1.0 - smoothstep(0.3, 0.6, t));

	float body = plate;
	float spark = 0.0;
	vec2 corner = vec2(aspect, 1.0) - abs(p);
	vec2 up = vec2(corner.x, corner.y * sign(p.y));
	for (int i = 0; i < 5; i++) {
		float n = float(i);
		float seed = hash(vec2(n * 3.7, sign(p.x) * 2.0 + sign(p.y)));
		float a = (n + 0.5 + 0.4 * (seed - 0.5)) / 5.0 * 1.5708;
		float far = 0.15 + 0.19 * fract(seed * 7.3);
		vec2 c = vec2(cos(a) * far * 1.25, sin(a) * far) + vec2(0.05);
		float size = (0.055 + 0.035 * fract(seed * 13.1)) * smoothstep(0.08 + 0.02 * n, 0.18 + 0.02 * n, t);
		if (size > 0.002) {
			vec2 q = vec2(up.x, corner.y);
			// Point down on both halves of the screen.
			vec2 local = vec2(q.x - c.x, (corner.y - c.y) * -sign(p.y));
			vec2 s = stone(local, vec2(0.0), size, seed);
			vec3 gem = mix(vec3(0.42, 0.50, 0.58), ICE, clamp(s.y, 0.0, 1.0));
			col = mix(col, gem + vec3(0.25) * step(0.95, s.y), s.x);
			body = max(body, s.x);
			float blink = pow(max(0.0, sin(t * 16.0 + seed * 40.0)), 6.0);
			spark = max(spark, glint(local, vec2(size * 0.35, -size * 0.35), size * 1.9) * blink);
		}
	}
	float shown = frame(0.85, UV);
	COLOR = vec4(min(col, vec3(1.0)) * body * shown + (PALE * squeeze * 0.5 + vec3(1.0) * spark * 0.9) * shown,
			frame(max(body, max(squeeze * 0.25, spark * 0.6)), UV));
}
