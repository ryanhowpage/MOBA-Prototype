shader_type spatial;
// Maser's ground patterns: waves, and what they do to a floor.
// Pattern numbers follow `grounds` in maser.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float wave_line(vec2 p, float high, float turns, float shift, float w) {
	return line(p.y - high*sin(p.x*turns + shift), w)*step(abs(p.x), 0.78);
}

float motif(vec2 p, float r, float a, float t) {
	if (pattern == 1) {
		// A bar of light down the middle of two prongs.
		float bar = 1.0 - smoothstep(0.09, 0.14, abs(p.x));
		float prongs = line(abs(p.x) - 0.36, 0.05)*step(-0.35, p.y);
		float yoke = line(length(p - vec2(0.0, -0.35)) - 0.36, 0.05)*step(p.y, -0.35);
		return bar*step(abs(p.y), 0.78)*0.8 + prongs*step(p.y, 0.62) + yoke;
	}
	if (pattern == 2) {
		// The fork's own mark, with its note going out on both sides.
		float ring_ = line(fract(r*3.0 - t*0.5) - 0.5, 0.13)*step(0.42, abs(cos(a)));
		return ring_*0.8 + line(abs(p.x) - 0.13, 0.04)*step(-0.1, p.y)*step(p.y, 0.4) + line(p.x, 0.04)*step(p.y, -0.1)*step(-0.4, p.y);
	}
	if (pattern == 3) {
		// Ripples, bent at the edges like a plate struck in the middle.
		float bent = r + 0.035*sin(a*6.0);
		return line(fract(bent*4.0 - t*0.8) - 0.5, 0.16)*(1.0 - 0.5*r);
	}
	if (pattern == 4) {
		// The wave that stands: both halves at once, pinned at its knots.
		float knots = 1.0 - smoothstep(0.05, 0.09, length(vec2(mod(p.x + 0.26, 0.52) - 0.26, p.y)));
		return wave_line(p, 0.34, PI/0.52, 0.0, 0.05) + wave_line(p, -0.34, PI/0.52, 0.0, 0.05) + knots*step(abs(p.x), 0.8);
	}
	// Two waves, one over the other, in step.
	return wave_line(p - vec2(0.0, 0.26), 0.16, 8.0, 0.0, 0.05) + wave_line(p + vec2(0.0, 0.26), 0.16, 8.0, 0.0, 0.05);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
