shader_type spatial;
// Meridian's ground patterns: the lines on a survey map.
// Pattern numbers follow `grounds` in meridian.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

// Height lines of two uneven hills.
float contours(vec2 p, float t) {
	float a = atan(p.y, p.x);
	float r = length(p)*(1.0 + 0.10*sin(a*3.0 + 0.6) + 0.06*sin(a*5.0));
	float h = 1.0 - r;
	h += 0.35*exp(-9.0*dot(p - vec2(0.42, -0.30), p - vec2(0.42, -0.30)));
	float f = abs(fract(h*6.0 - t*0.35) - 0.5);
	return smoothstep(0.34, 0.47, f);
}

float motif(vec2 p, float r, float a, float t) {
	float cross_ = line(min(abs(p.x), abs(p.y)), 0.03)*step(max(abs(p.x), abs(p.y)), 0.34);
	if (pattern == 1) {
		return cross_ + line(max(abs(p.x), abs(p.y)) - 0.52, 0.04);
	}
	if (pattern == 2) {
		float v = abs(p.x)*0.8 + p.y;
		return line(fract(v*2.2 - t*0.8) - 0.5, 0.16)*step(abs(p.x), 0.42)*step(r, 0.8) + line(abs(p.x) - 0.52, 0.03)*step(r, 0.85);
	}
	if (pattern == 3) {
		return contours(p, t)*step(r, 0.88);
	}
	if (pattern == 4) {
		float posts = line(length(vec2(abs(p.x) - 0.55, p.y)) - 0.13, 0.045);
		return posts + line(abs(p.y) - 0.10, 0.03)*step(abs(p.x), 0.44) + line(p.y, 0.025)*step(abs(p.x), 0.44);
	}
	if (pattern == 5) {
		// Meridians and parallels of a globe seen from the side.
		float out_ = line(r - 0.78, 0.03);
		float edge = sqrt(max(0.6084 - p.y*p.y, 0.0));
		for (int i = 0; i < 3; i++) {
			out_ += line(abs(p.x) - edge*float(i)*0.38, 0.026)*step(r, 0.78);
		}
		return out_ + line(abs(mod(p.y + 0.13, 0.26) - 0.13), 0.02)*step(r, 0.78);
	}
	return cross_ + line(r - 0.52, 0.03) + 0.6*line(mod(a, TAU/16.0) - TAU/32.0, 0.03)*step(0.52, r)*step(r, 0.66);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
