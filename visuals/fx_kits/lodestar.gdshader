shader_type spatial;
// Lodestar's ground patterns: compass roses and star charts.
// Pattern numbers follow `grounds` in lodestar.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// The outline of a star with `n` points, `r0` at their tips.
float rose(float r, float a, float n, float r0, float waist) {
	float s = abs(mod(a, TAU/n) - TAU/n*0.5)/(TAU/n*0.5);
	return line(r - mix(waist, r0, pow(s, 3.0)), 0.045);
}

float chart(vec2 p, float r, float a, float turn) {
	float out_ = 0.0;
	for (int i = 0; i < 7; i++) {
		float k = float(i)*TAU/7.0 + turn;
		float far = i % 2 == 0 ? 0.62 : 0.40;
		float k2 = float((i + 1) % 7)*TAU/7.0 + turn;
		float far2 = (i + 1) % 7 % 2 == 0 ? 0.62 : 0.40;
		vec2 q = vec2(cos(k), sin(k))*far;
		vec2 w = vec2(cos(k2), sin(k2))*far2 - q;
		float along = clamp(dot(p - q, w)/dot(w, w), 0.0, 1.0);
		out_ += (1.0 - smoothstep(0.03, 0.075, length(p - q))) + 0.6*line(length(p - q - w*along), 0.022);
	}
	return min(out_, 1.0);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		return line(p.x, 0.04)*step(abs(p.y), 0.75) + rose(r, a + PI*0.25, 4.0, 0.55, 0.12);
	}
	if (pattern == 2) {
		float links = line(abs(p.x) - 0.12*sin(p.y*9.0 - t*3.0), 0.05)*step(abs(p.y), 0.72);
		return links + line(length(vec2(p.x, abs(p.y) - 0.72)) - 0.10, 0.04);
	}
	if (pattern == 3) {
		return chart(p, r, a, t*0.15);
	}
	if (pattern == 4) {
		float dial = line(r - 0.80, 0.025) + step(0.80, r)*step(r, 0.88)*line(mod(a, TAU/24.0) - TAU/48.0, 0.02);
		return dial + rose(r, a + PI*0.25, 4.0, 0.76, 0.14) + 0.6*rose(r, a, 4.0, 0.46, 0.15);
	}
	return rose(r, a, 4.0, 0.62, 0.13) + line(r - 0.74, 0.03);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
