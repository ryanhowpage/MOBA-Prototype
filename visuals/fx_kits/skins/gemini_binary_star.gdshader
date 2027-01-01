shader_type spatial;
// Binary Star's ground patterns: two stars that change places on one orbit,
// and the wide double orbit of Undock. Pattern numbers follow `grounds` in
// gemini.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// A small sun `s` big with short rays.
float sun(vec2 p, float s, float t) {
	float r = length(p) / s;
	float a = atan(p.y, p.x);
	float ray = 1.0 + 0.45 * pow(abs(cos(a * 4.0 + t)) + 0.0001, 6.0);
	return 1.0 - smoothstep(0.55 * ray, 0.65 * ray, r);
}

float motif(vec2 p, float r, float a, float t) {
	float w = t * 1.6;
	vec2 at = vec2(cos(w), sin(w));
	if (pattern == 0) {
		return line(r - 0.52, 0.03) + sun(p - at * 0.52, 0.16, t) + sun(p + at * 0.52, 0.16, -t);
	}
	float one = line(length(p - vec2(0.13, 0.0)) - 0.55, 0.014);
	float two = line(length(p + vec2(0.13, 0.0)) - 0.55, 0.014);
	return one + two + sun(p - vec2(0.13, 0.0) - at * 0.55, 0.07, t) + sun(p + vec2(0.13, 0.0) + at * 0.55, 0.07, -t);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
