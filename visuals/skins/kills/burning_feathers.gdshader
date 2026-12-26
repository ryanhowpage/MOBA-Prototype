shader_type canvas_item;
// Icarus: burning feathers drift down both sides of the screen, their edges
// alight, with sun fire behind them.

#include "kill_frame.gdshaderinc"

const vec3 CREAM = vec3(1.0, 0.93, 0.76);
const vec3 SUN = vec3(1.0, 0.72, 0.24);

// A feather one unit long along y: x how much of it is here, y its burning rim.
vec2 feather(vec2 v, float burnt) {
	float u = v.y + 0.5;
	if (u < 0.0 || u > 1.0) {
		return vec2(0.0);
	}
	float wide = 0.125 * pow(max(sin(PI * pow(u, 0.75)), 0.0), 0.7) * smoothstep(0.0, 0.16, u);
	float barb = 0.007 * sin((u * 1.0 + abs(v.x) * 1.4) * 60.0);
	float d = abs(v.x + 0.05 * sin(u * 3.0)) - wide - barb;
	float quill = smoothstep(0.016, 0.008, abs(v.x + 0.05 * sin(u * 3.0)));
	// It burns from the tip up.
	float line_ = 1.0 - burnt + 0.09 * (noise(vec2(v.x * 22.0, u * 9.0)) - 0.5);
	float left = smoothstep(0.02, 0.0, u - line_);
	float rim = exp(-abs(u - line_) * 15.0);
	float body = max(smoothstep(0.012, 0.0, d), quill);
	return vec2(body * left, max(body * rim, 0.35 * quill * left));
}

void fragment() {
	vec2 p = spot(UV);
	vec2 sum = vec2(0.0);
	for (int i = 0; i < 18; i++) {
		float n = float(i);
		float side = mod(n, 2.0) < 0.5 ? -1.0 : 1.0;
		float h = hash(vec2(n, 3.0));
		float size = 0.30 + 0.20 * hash(vec2(n, 7.0));
		float fall = -1.15 + 2.1 * fract(h + 0.21 * n) + t * (0.55 + 0.4 * h);
		float sway = 0.09 * sin(t * 6.0 + n * 1.9);
		vec2 at = vec2(side * (aspect - 0.10 - 0.26 * hash(vec2(n, 11.0))) + sway, fall);
		float turn = 0.7 * sin(t * 4.0 + n * 2.3) + side * 0.5;
		vec2 v = (p - at) / size;
		v = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * v;
		sum = max(sum, feather(vec2(v.x, -v.y), clamp(t * 0.95 - 0.3 * h, 0.0, 1.0)));
	}
	// The sun behind it all, coming in from the sides.
	float in_ = aspect - abs(p.x);
	float blaze = smoothstep(0.55, 0.0, in_) * (0.35 + 0.65 * noise(vec2(abs(p.x) * 4.0 + t * 3.0, p.y * 3.5 + t * 2.0)));
	vec3 col = mix(SUN, CREAM, sum.x);
	col = mix(col, vec3(1.0, 0.62, 0.14), clamp(sum.y, 0.0, 1.0));
	COLOR = vec4(col, frame(max(max(sum.x * 0.95, sum.y), 0.42 * blaze), UV));
}
