shader_type spatial;
// Chorus's ground patterns: tones drawn as rings, the way a dish hears them.
// Pattern numbers follow `grounds` in chorus.gd.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://visuals/shaders/fx_ground_base.gdshaderinc"

float motif(vec2 p, float r, float a, float t) {
	float tone = 0.05*sin(a*12.0 - t*3.0);
	float heart = line(r - 0.16, 0.05);
	if (pattern == 0) {
		// Two tones, one inside the other.
		return heart + line(r - 0.42 - tone, 0.05) + line(r - 0.62 + tone, 0.04);
	}
	if (pattern == 1) {
		// A carrier wave climbing its beam.
		float beam = line(p.x - 0.18*sin(p.y*9.0 - t*4.0), 0.06)*step(abs(p.y), 0.7);
		return beam + line(r - 0.74, 0.04);
	}
	if (pattern == 2) {
		// Five lines of a staff.
		float staff = 0.0;
		for (int i = -2; i <= 2; i++) {
			staff += line(p.y - float(i)*0.14 - 0.05*sin(p.x*4.0 + t), 0.025);
		}
		return staff*step(r, 0.7) + 0.7*line(r - 0.74, 0.04);
	}
	if (pattern == 3) {
		// Clipped, torn rings.
		float torn = 0.09*(hash(vec2(floor(a*7.0), floor(t*12.0))) - 0.5);
		return heart + line(r - 0.4 - torn, 0.05) + line(r - 0.66 + torn, 0.05);
	}
	// The mast and what it sends.
	float rays = line(abs(fract(a/6.2831853*8.0) - 0.5), 0.05)*step(0.24, r)*step(r, 0.42);
	return heart + rays + line(fract(r*4.0 - t*0.5) - 0.5, 0.16)*step(0.45, r)*step(r, 0.8);
}

#include "res://visuals/shaders/fx_ground_frame.gdshaderinc"
