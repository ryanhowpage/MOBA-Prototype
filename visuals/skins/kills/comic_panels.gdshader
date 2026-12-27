shader_type canvas_item;
// Issue Number One's kill effect: comic panels slide in from the edges of the
// screen, ink borders, printed dots and speed lines, and slide out again.
render_mode blend_premul_alpha, unshaded;

#include "kill_frame.gdshaderinc"

const vec3 INK = vec3(0.06, 0.045, 0.08);
const vec3 PAPER = vec3(0.97, 0.95, 0.89);
const vec3 SUN = vec3(1.0, 0.80, 0.16);
const vec3 VIOLET = vec3(0.50, 0.26, 0.74);
const float WIDE = 0.34; // how far a panel reaches in from the edge

void fragment() {
	vec2 p = spot(UV);
	// Which edge this point belongs to: `along` runs with it, `deep` in from it.
	vec2 in_ = vec2(aspect, 1.0) - abs(p);
	bool flat_ = in_.y < in_.x * 0.8;
	float along = flat_ ? p.x : p.y;
	float deep = flat_ ? in_.y : in_.x;
	float corner = abs(in_.y - in_.x * 0.8) * 0.78;
	float wall = (flat_ ? 0.0 : 2.0) + step(0.0, flat_ ? p.y : p.x);

	// Two or three panels to an edge, cut on a slant.
	float share = (flat_ ? 0.74 : 0.86);
	float lean = (hash(vec2(wall, 4.0)) - 0.5) * 0.7;
	float u = (along + deep * lean) / share + (flat_ ? 0.5 : 0.0) + 0.13 * wall;
	float n = floor(u);
	float own = hash(vec2(n, wall * 7.0 + 1.0));
	float cut = min(min(fract(u), 1.0 - fract(u)) * share, corner);

	// Each one slides in by itself, with a bump at the end, and goes the same way.
	float come = clamp((t - own * 0.07) / 0.17, 0.0, 1.0);
	float shift = pow(1.0 - come, 3.0) - 0.10 * sin(come * PI) * step(0.5, come);
	shift += smoothstep(0.60 + own * 0.10, 0.92, t);
	float reach = (WIDE + 0.07 * (own - 0.5) + along * lean * 0.10) - shift * 0.46;
	float left = reach - deep;
	float body = min(left, cut - 0.012);
	float here = smoothstep(0.0, 0.006, body);
	float line = 1.0 - smoothstep(0.020, 0.027, body);
	float inside = smoothstep(0.036, 0.042, body);

	// Printed dots, bigger toward the edge of the page, and speed lines at the kill.
	mat2 turn = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82));
	vec2 dot_ = fract(turn * p * 19.0) - 0.5;
	float ink_dot = 1.0 - smoothstep(-0.03, 0.03, length(dot_) - mix(0.12, 0.52, clamp(1.0 - deep / WIDE, 0.0, 1.0)));
	bool gold = own > 0.42;
	vec3 fill = mix(gold ? mix(SUN, PAPER, 0.45) : mix(VIOLET, PAPER, 0.45), gold ? SUN : VIOLET, ink_dot);
	float a = atan(p.y, p.x) * 34.0;
	float ray = hash(vec2(floor(a), floor(t * 14.0)));
	float streak = step(0.56, ray) * (1.0 - smoothstep(0.10, 0.34, abs(fract(a) - 0.5) + 0.32 * (1.0 - ray) * clamp(deep / WIDE, 0.0, 1.0)));
	fill = mix(fill, INK, streak * 0.9);
	vec3 col = mix(PAPER, fill, inside);
	col = mix(col, INK, line);
	// A few loose speed lines in front of the panels while they arrive.
	float loose = streak * step(0.80, ray) * (1.0 - here) * smoothstep(0.02, 0.10, t) * (1.0 - smoothstep(0.35, 0.6, t));
	COLOR = vec4(col * here * frame(0.85, UV) + INK * loose * frame(0.6, UV), frame(max(here * 0.85, loose * 0.6), UV));
}
